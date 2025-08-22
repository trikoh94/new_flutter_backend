import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/portfolio_model.dart';
import '../models/mind_map_model.dart';
import '../models/idea_model.dart';
import '../models/project_model.dart';
import '../models/category.dart' as app_models;
import '../models/idea_status.dart';
import 'local_storage.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import '../repositories/idea_repository.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:uuid/uuid.dart';

class FirebaseService implements IdeaRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final LocalStorage _localStorage;
  String? _userId;
  final ImagePicker _picker = ImagePicker();

  FirebaseService({required LocalStorage localStorage})
      : _localStorage = localStorage {
    _userId = _auth.currentUser?.uid;
    _auth.authStateChanges().listen((user) {
      _userId = user?.uid;
      if (user == null) {
        _localStorage.clear();
      }
    });
  }

  void _initUserId() {
    _userId = _auth.currentUser?.uid;
  }

  String? get currentUserId => _userId;

  // Auth
  User? get currentUser => _auth.currentUser;

  // Authentication
  Future<UserCredential> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Failed to sign in: ${e.toString()}');
    }
  }

  Future<UserCredential> signUp(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      throw Exception('Failed to sign up: ${e.toString()}');
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
      _userId = null;
      await _localStorage.clear();
    } catch (e) {
      throw Exception('Failed to sign out: ${e.toString()}');
    }
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      throw Exception('Failed to reset password: ${e.toString()}');
    }
  }

  // Portfolio
  Future<List<PortfolioModel>> getPortfolios() async {
    try {
      final userId = currentUserId;
      if (userId == null) {
        print('[getPortfolios] No userId available');
        return [];
      }

      print('[getPortfolios] Fetching portfolios for user: $userId');
      final snapshot = await _firestore
          .collection('portfolios')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      print('[getPortfolios] Found ${snapshot.docs.length} portfolios');

      // 중복 제거를 위한 Map 사용
      final Map<String, PortfolioModel> uniquePortfolios = {};

      for (var doc in snapshot.docs) {
        try {
          final portfolio = PortfolioModel.fromFirestore(doc);
          // 같은 프로젝트의 포트폴리오가 있다면 최신 버전만 유지
          if (!uniquePortfolios.containsKey(portfolio.projectIds.first) ||
              uniquePortfolios[portfolio.projectIds.first]!
                  .createdAt
                  .isBefore(portfolio.createdAt)) {
            uniquePortfolios[portfolio.projectIds.first] = portfolio;
          }
        } catch (e) {
          print('[getPortfolios] Error parsing portfolio ${doc.id}: $e');
        }
      }

      final portfolios = uniquePortfolios.values.toList();
      print('[getPortfolios] Returning ${portfolios.length} unique portfolios');
      return portfolios;
    } catch (e) {
      print('[getPortfolios] Error: $e');
      return [];
    }
  }

  Future<List<PortfolioModel>> getPortfoliosByProject(String projectId) async {
    final snapshot = await _firestore
        .collection('portfolios')
        .where('projectId', isEqualTo: projectId)
        .get();
    return snapshot.docs
        .map((doc) => PortfolioModel.fromFirestore(doc))
        .toList();
  }

  Future<PortfolioModel?> getPortfolio(String id) async {
    try {
      final doc = await _firestore.collection('portfolios').doc(id).get();
      if (doc.exists) {
        return PortfolioModel.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting portfolio: $e');
      return null;
    }
  }

  Future<T> _retryOperation<T>(Future<T> Function() operation,
      {int maxRetries = 3}) async {
    int retries = 0;
    while (retries < maxRetries) {
      try {
        return await operation();
      } catch (e) {
        retries++;
        print(
            '[FirebaseService] Operation failed (attempt $retries/$maxRetries): $e');
        if (retries == maxRetries) rethrow;
        await Future.delayed(Duration(seconds: retries));
      }
    }
    throw Exception('Max retries exceeded');
  }

  Future<PortfolioModel?> getPortfolioById(String id) async {
    try {
      final doc = await _retryOperation(
          () => _firestore.collection('portfolios').doc(id).get());
      if (!doc.exists) return null;
      return PortfolioModel.fromFirestore(doc);
    } catch (e) {
      print('[FirebaseService] Error getting portfolio $id: $e');
      rethrow;
    }
  }

  Future<PortfolioModel> createPortfolio(PortfolioModel portfolio) async {
    try {
      final docRef = await _retryOperation(() =>
          _firestore.collection('portfolios').add(portfolio.toFirestore()));
      final doc = await docRef.get();
      return PortfolioModel.fromFirestore(doc);
    } catch (e) {
      print('[FirebaseService] Error creating portfolio: $e');
      rethrow;
    }
  }

  Future<void> updatePortfolio(PortfolioModel portfolio) async {
    try {
      // 먼저 문서가 존재하는지 확인
      final docRef = _firestore.collection('portfolios').doc(portfolio.id);
      final doc = await docRef.get();

      if (doc.exists) {
        // 문서가 존재하면 update
        await docRef.update(portfolio.toFirestore());
      } else {
        // 문서가 존재하지 않으면 set (새로 생성)
        await docRef.set(portfolio.toFirestore());
        print('[FirebaseService] Portfolio document created: ${portfolio.id}');
      }
    } catch (e) {
      print('Error updating portfolio: $e');
      rethrow;
    }
  }

  Future<void> deletePortfolio(String id) async {
    await _firestore.collection('portfolios').doc(id).delete();
    final portfolios = await _localStorage.getPortfolios();
    portfolios.removeWhere((portfolio) => portfolio.id == id);
    await _localStorage.savePortfolios(portfolios);
  }

  // Mind Map
  Future<List<MindMapModel>> getMindMaps() async {
    final userId = _auth.currentUser?.uid ?? '';
    final snapshot = await _firestore.collection('mind_maps').get();
    return snapshot.docs
        .map((doc) => MindMapModel.fromFirestore(doc, userId: userId))
        .toList();
  }

  Future<MindMapModel> getMindMap(String id) async {
    final userId = _auth.currentUser?.uid ?? '';
    final doc = await _firestore.collection('mind_maps').doc(id).get();
    return MindMapModel.fromFirestore(doc, userId: userId);
  }

  Future<void> createMindMap(MindMapModel mindMap) async {
    await _firestore
        .collection('mind_maps')
        .doc(mindMap.id)
        .set(mindMap.toFirestore());
  }

  Future<void> updateMindMap(MindMapModel mindMap) async {
    await _firestore
        .collection('mind_maps')
        .doc(mindMap.id)
        .update(mindMap.toFirestore());
  }

  Future<void> deleteMindMap(String id) async {
    await _firestore.collection('mind_maps').doc(id).delete();
  }

  // Category operations
  Future<List<app_models.Category>> getCategories() async {
    final snapshot = await _firestore.collection('categories').get();
    final List<app_models.Category> categories = snapshot.docs
        .map((doc) => app_models.Category.fromFirestore(doc))
        .toList()
        .cast<app_models.Category>();
    return categories;
  }

  Future<void> createCategory(app_models.Category category) async {
    await _firestore
        .collection('categories')
        .doc(category.id)
        .set(category.toFirestore());
    final List<app_models.Category> categories = await getCategories();
    await _localStorage.saveCategories(categories);
  }

  Future<void> updateCategory(app_models.Category category) async {
    await _firestore
        .collection('categories')
        .doc(category.id)
        .update(category.toFirestore());
    final List<app_models.Category> categories = await getCategories();
    await _localStorage.saveCategories(categories);
  }

  Future<void> deleteCategory(String id) async {
    await _firestore.collection('categories').doc(id).delete();
    final List<app_models.Category> categories = await getCategories();
    await _localStorage.saveCategories(categories);
  }

  // Idea operations
  @override
  Future<List<IdeaModel>> getIdeas([String? projectId]) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('[getIdeas] No userId');
        return [];
      }

      List<IdeaModel> ideas = [];

      if (projectId != null && projectId.isNotEmpty && projectId != 'default') {
        print('[getIdeas] Fetching ideas for projectId: $projectId');
        try {
          final ideasSnapshot = await _firestore
              .collection('projects')
              .doc(projectId)
              .collection('ideas')
              .where('userId', isEqualTo: userId)
              .get();

          ideas = ideasSnapshot.docs
              .map((doc) {
                try {
                  return IdeaModel.fromFirestore(doc);
                } catch (e) {
                  print('[getIdeas] Error parsing idea document ${doc.id}: $e');
                  return null;
                }
              })
              .whereType<IdeaModel>()
              .toList();
        } catch (e) {
          print('[getIdeas] Error fetching project ideas: $e');
        }
      } else {
        // Get ideas without a project
        print('[getIdeas] Fetching ideas without project');
        try {
          final ideasSnapshot = await _firestore
              .collection('ideas')
              .where('userId', isEqualTo: userId)
              .get();

          ideas = ideasSnapshot.docs
              .map((doc) {
                try {
                  return IdeaModel.fromFirestore(doc);
                } catch (e) {
                  print('[getIdeas] Error parsing idea document ${doc.id}: $e');
                  return null;
                }
              })
              .whereType<IdeaModel>()
              .toList();
        } catch (e) {
          print('[getIdeas] Error fetching root ideas: $e');
        }

        // Get ideas from all projects
        print('[getIdeas] Fetching all projects for user $userId');
        try {
          final projectsSnapshot = await _firestore
              .collection('projects')
              .where('userId', isEqualTo: userId)
              .get();

          if (projectsSnapshot.docs.isNotEmpty) {
            final futures = projectsSnapshot.docs.map((projectDoc) async {
              try {
                final projectIdeasSnapshot = await _firestore
                    .collection('projects')
                    .doc(projectDoc.id)
                    .collection('ideas')
                    .where('userId', isEqualTo: userId)
                    .get();

                return projectIdeasSnapshot.docs
                    .map((doc) {
                      try {
                        return IdeaModel.fromFirestore(doc);
                      } catch (e) {
                        print(
                            '[getIdeas] Error parsing project idea document ${doc.id}: $e');
                        return null;
                      }
                    })
                    .whereType<IdeaModel>()
                    .toList();
              } catch (e) {
                print(
                    '[getIdeas] Error fetching ideas for project ${projectDoc.id}: $e');
                return <IdeaModel>[];
              }
            });

            final projectIdeas = await Future.wait(futures);
            ideas.addAll(projectIdeas.expand((ideas) => ideas));
          }
        } catch (e) {
          print('[getIdeas] Error fetching projects: $e');
        }
      }

      print('[getIdeas] Total ideas found: ${ideas.length}');
      return ideas;
    } catch (e) {
      print('[getIdeas] Error: $e');
      return await _localStorage.getIdeas();
    }
  }

  @override
  Future<IdeaModel?> getIdea(String id) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return null;

      print('Looking for idea $id in root ideas collection...');
      // Try to find the idea in the root ideas collection
      final doc = await _firestore.collection('ideas').doc(id).get();
      if (doc.exists) {
        print('Found idea $id in root ideas collection');
        return IdeaModel.fromFirestore(doc);
      }

      print('Looking for idea $id in project collections...');
      // If not found, search in project collections
      final projects = await _firestore
          .collection('projects')
          .where('userId', isEqualTo: userId)
          .get();

      for (var project in projects.docs) {
        final ideaDoc = await _firestore
            .collection('projects')
            .doc(project.id)
            .collection('ideas')
            .doc(id)
            .get();
        if (ideaDoc.exists) {
          print('Found idea $id in project ${project.id}');
          return IdeaModel.fromFirestore(ideaDoc);
        }
      }

      print('Looking for idea $id in local storage...');
      // If not found in Firestore, try local storage
      final localIdea = await _localStorage.getIdea(id);
      if (localIdea != null) {
        print('Found idea $id in local storage');
        return localIdea;
      }

      print('Idea $id not found anywhere');
      return null;
    } catch (e) {
      print('Error getting idea $id: $e');
      // If all else fails, try local storage
      return await _localStorage.getIdea(id);
    }
  }

  Future<void> createIdea(IdeaModel idea) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Ensure projectId is not empty
      final projectId = idea.projectId ?? 'default';
      final ideaWithProject = idea.copyWith(projectId: projectId);

      // Ensure userId is set
      final ideaWithUserId = ideaWithProject.copyWith(userId: userId);

      print('Creating idea: ${ideaWithUserId.toJson()}');

      // Store in the main ideas collection
      await _firestore
          .collection('ideas')
          .doc(ideaWithUserId.id)
          .set(ideaWithUserId.toFirestore());
      print('Saved idea ${ideaWithUserId.id} to main collection');

      // If projectId is provided and not 'default', also store in the project's ideas collection
      if (projectId != 'default') {
        try {
          await _firestore
              .collection('projects')
              .doc(projectId)
              .collection('ideas')
              .doc(ideaWithUserId.id)
              .set(ideaWithUserId.toFirestore());
          print(
              'Saved idea ${ideaWithUserId.id} to project $projectId collection');
        } catch (e) {
          print('Error saving to project collection: $e');
          // Continue even if project save fails
        }
      }

      // Update local storage
      try {
        final ideas = await _localStorage.getIdeas();
        ideas.add(ideaWithUserId);
        await _localStorage.saveIdeas(ideas);
        print('Updated local storage with idea ${ideaWithUserId.id}');
      } catch (e) {
        print('Error updating local storage: $e');
        // Continue even if local storage update fails
      }
    } catch (e) {
      print('Error in createIdea: $e');
      throw Exception('Failed to create idea: $e');
    }
  }

  @override
  Future<void> updateIdea(IdeaModel idea) async {
    try {
      // Update in the main ideas collection
      await _firestore
          .collection('ideas')
          .doc(idea.id)
          .update(idea.toFirestore());

      // If projectId is provided and not 'default', also update in the project's ideas collection
      if (idea.projectId != 'default') {
        await _firestore
            .collection('projects')
            .doc(idea.projectId)
            .collection('ideas')
            .doc(idea.id)
            .update(idea.toFirestore());
      }

      // Update local storage
      final ideas = await _localStorage.getIdeas();
      final index = ideas.indexWhere((i) => i.id == idea.id);
      if (index != -1) {
        ideas[index] = idea;
        await _localStorage.saveIdeas(ideas);
      }
    } catch (e) {
      throw Exception('Failed to update idea: $e');
    }
  }

  @override
  Future<void> deleteIdea(String id) async {
    try {
      // Get the idea first to check its projectId
      final ideaDoc = await _firestore.collection('ideas').doc(id).get();
      if (!ideaDoc.exists) {
        print('Idea $id not found in main collection');
        return;
      }

      final idea = IdeaModel.fromFirestore(ideaDoc);
      final projectId = idea.projectId ?? 'default';

      // Delete from the main ideas collection
      await _firestore.collection('ideas').doc(id).delete();
      print('Deleted idea $id from main collection');

      // If projectId is not 'default', also delete from the project's ideas collection
      if (projectId != 'default') {
        try {
          await _firestore
              .collection('projects')
              .doc(projectId)
              .collection('ideas')
              .doc(id)
              .delete();
          print('Deleted idea $id from project $projectId collection');
        } catch (e) {
          print('Error deleting from project collection: $e');
          // Continue even if project deletion fails
        }
      }

      // Update local storage
      try {
        final ideas = await _localStorage.getIdeas();
        ideas.removeWhere((idea) => idea.id == id);
        await _localStorage.saveIdeas(ideas);
        print('Updated local storage after deleting idea $id');
      } catch (e) {
        print('Error updating local storage: $e');
        // Continue even if local storage update fails
      }
    } catch (e) {
      print('Error in deleteIdea: $e');
      throw Exception('Failed to delete idea: $e');
    }
  }

  // Portfolio Analysis
  Future<void> saveToPortfolio(String projectId, String ideaId,
      Map<String, dynamic> analysisData) async {
    try {
      await _firestore
          .collection('projects')
          .doc(projectId)
          .collection('ideas')
          .doc(ideaId)
          .collection('portfolio_analysis')
          .doc('latest')
          .set({
        ...analysisData,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to save portfolio analysis: $e');
    }
  }

  // Project operations
  Future<List<ProjectModel>> getProjects() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        return [];
      }

      final snapshot = await _firestore
          .collection('projects')
          .where('userId', isEqualTo: userId)
          .get();

      return snapshot.docs
          .map((doc) => ProjectModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get projects: $e');
    }
  }

  Future<ProjectModel?> getProject(String projectId) async {
    try {
      print('[getProject] called with id: $projectId');
      final doc = await _firestore.collection('projects').doc(projectId).get();
      if (!doc.exists) {
        print('[getProject] Project not found for id: $projectId');
        return null;
      }
      print('[getProject] Project found: [36m${doc.data()}[0m');
      return ProjectModel.fromFirestore(doc);
    } catch (e) {
      print('[getProject] Error: $e');
      return null;
    }
  }

  Future<void> createProject(ProjectModel project) async {
    try {
      print('[createProject] Creating project: ${project.toJson()}');
      final userId = _auth.currentUser?.uid;
      if (userId == null) throw Exception('User not authenticated');

      // Generate a new UUID if project.id is empty
      final projectId = project.id.isEmpty ? const Uuid().v4() : project.id;
      print('[createProject] Generated project ID: $projectId');

      final projectWithId = project.copyWith(
        id: projectId,
        userId: userId,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      print('[createProject] Project with ID: ${projectWithId.toJson()}');

      await _firestore
          .collection('projects')
          .doc(projectId)
          .set(projectWithId.toFirestore());

      print('[createProject] Project created successfully with ID: $projectId');
    } catch (e) {
      print('[createProject] Error: $e');
      print('[createProject] Project object: ${project.toJson()}');
      throw Exception('Failed to create project: $e');
    }
  }

  Future<void> updateProject(ProjectModel project) async {
    try {
      await _firestore
          .collection('projects')
          .doc(project.id)
          .update(project.toFirestore());
    } catch (e) {
      throw Exception('Failed to update project: $e');
    }
  }

  Future<void> deleteProject(String projectId) async {
    try {
      // First, delete all ideas associated with this project
      final ideasSnapshot = await _firestore
          .collection('projects')
          .doc(projectId)
          .collection('ideas')
          .get();

      final batch = _firestore.batch();
      for (var doc in ideasSnapshot.docs) {
        batch.delete(doc.reference);
      }

      // Then delete the project document
      batch.delete(_firestore.collection('projects').doc(projectId));

      // Commit the batch
      await batch.commit();
    } catch (e) {
      print('[deleteProject] Error: $e');
      rethrow;
    }
  }

  // Community
  @override
  Future<List<IdeaModel>> getSharedIdeas() async {
    try {
      print('Fetching shared ideas...');
      final snapshot = await _firestore
          .collectionGroup('ideas')
          .where('isShared', isEqualTo: true)
          .orderBy('sharedAt', descending: true)
          .get();

      print('Found ${snapshot.docs.length} shared ideas');
      final ideas = snapshot.docs
          .map((doc) {
            try {
              return IdeaModel.fromFirestore(doc);
            } catch (e) {
              print('Error parsing idea document ${doc.id}: $e');
              return null;
            }
          })
          .whereType<IdeaModel>()
          .toList();

      print('Successfully parsed ${ideas.length} shared ideas');
      return ideas;
    } catch (e) {
      print('Error fetching shared ideas: $e');
      // If Firebase fails, try local storage
      try {
        final localIdeas = await _localStorage.getIdeas();
        final sharedIdeas = localIdeas
            .where((idea) => idea.metadata['isShared'] == true)
            .toList();
        print(
            'Falling back to ${sharedIdeas.length} shared ideas from local storage');
        return sharedIdeas;
      } catch (e) {
        print('Error getting shared ideas from local storage: $e');
        return [];
      }
    }
  }

  // Implementation Plan
  Future<Map<String, dynamic>> generateImplementationPlan(
      Map<String, dynamic> data) async {
    try {
      // TODO: Implement local implementation plan generation
      return {
        'status': 'success',
        'message': 'Implementation plan generated locally',
        'data': data
      };
    } catch (e) {
      print('Error generating implementation plan: $e');
      throw Exception('Failed to generate implementation plan');
    }
  }

  Stream<List<DocumentSnapshot>> getRecentIdeasSnapshot() {
    return _firestore
        .collection('ideas')
        .orderBy('createdAt', descending: true)
        .limit(20)
        .snapshots()
        .map((snapshot) => snapshot.docs);
  }

  @override
  Future<List<IdeaModel>> getRecentIdeas({int limit = 10}) async {
    try {
      final snapshot = await _firestore
          .collection('ideas')
          .where('userId', isEqualTo: _userId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();
      return snapshot.docs.map((doc) => IdeaModel.fromFirestore(doc)).toList();
    } catch (e) {
      throw Exception('Failed to get recent ideas: $e');
    }
  }

  Future<void> assignIdeaToProject(
      String ideaId, String projectId, String projectName) {
    return _firestore.collection('ideas').doc(ideaId).update({
      'projectId': projectId,
      'projectName': projectName,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<List<IdeaModel>> getProjectIdeas(String projectId) async {
    try {
      print('[getProjectIdeas] Fetching ideas for project: $projectId');

      // Get ideas from the main ideas collection that belong to this project
      final snapshot = await _firestore
          .collection('ideas')
          .where('projectId', isEqualTo: projectId)
          .orderBy('createdAt', descending: true)
          .get();

      final ideas =
          snapshot.docs.map((doc) => IdeaModel.fromFirestore(doc)).toList();

      print(
          '[getProjectIdeas] Found ${ideas.length} ideas for project $projectId');

      // Remove duplicates based on idea ID
      final uniqueIdeas = <String, IdeaModel>{};
      for (final idea in ideas) {
        uniqueIdeas[idea.id] = idea;
      }

      final deduplicatedIdeas = uniqueIdeas.values.toList();
      print(
          '[getProjectIdeas] After deduplication: ${deduplicatedIdeas.length} unique ideas');

      return deduplicatedIdeas;
    } catch (e) {
      print('[getProjectIdeas] Error: $e');
      // Fallback to local storage
      try {
        final localIdeas = await _localStorage.getIdeas();
        final projectIdeas =
            localIdeas.where((idea) => idea.projectId == projectId).toList();
        print(
            '[getProjectIdeas] Fallback to local storage: ${projectIdeas.length} ideas');
        return projectIdeas;
      } catch (e) {
        print('[getProjectIdeas] Local storage fallback error: $e');
        return [];
      }
    }
  }

  Future<void> logout() async {
    try {
      // Clear local storage
      await _localStorage.clear();

      // Sign out from Firebase
      await _auth.signOut();
    } catch (e) {
      print('Error during logout: $e');
      rethrow;
    }
  }

  // Sync methods
  Future<void> syncIdeas() async {
    try {
      final localIdeas = await _localStorage.getIdeas();
      final serverIdeas = await getIdeas();

      for (final localIdea in localIdeas) {
        final serverIdea = serverIdeas.firstWhere(
          (idea) => idea.id == localIdea.id,
          orElse: () => localIdea,
        );

        // If server idea is newer, update local
        if (serverIdea.updatedAt != null &&
            localIdea.updatedAt != null &&
            serverIdea.updatedAt!.isAfter(localIdea.updatedAt!)) {
          await _localStorage.saveIdea(serverIdea);
        }
        // If local idea is newer, update server
        else if (localIdea.updatedAt != null &&
            (serverIdea.updatedAt == null ||
                localIdea.updatedAt!.isAfter(serverIdea.updatedAt!))) {
          await updateIdea(localIdea);
        }
      }

      // Add new ideas from server that don't exist locally
      for (final serverIdea in serverIdeas) {
        if (!localIdeas.any((idea) => idea.id == serverIdea.id)) {
          await _localStorage.saveIdea(serverIdea);
        }
      }
    } catch (e) {
      print('Error syncing ideas: $e');
      rethrow;
    }
  }

  Future<void> syncProjects() async {
    final localProjects = await _localStorage.getProjects();
    final serverProjects = await getProjects();

    // Update local storage with server data
    await _localStorage.saveProjects(serverProjects);

    // Update server with local changes
    for (final localProject in localProjects) {
      final serverProject = serverProjects.firstWhere(
        (project) => project.id == localProject.id,
        orElse: () => localProject,
      );
      if (serverProject.updatedAt.isBefore(localProject.updatedAt)) {
        await updateProject(localProject);
      }
    }
  }

  Future<void> syncPortfolios() async {
    final localPortfolios = await _localStorage.getPortfolios();
    final serverPortfolios = await getPortfolios();

    // Update local storage with server data
    await _localStorage.savePortfolios(serverPortfolios);

    // Update server with local changes
    for (final localPortfolio in localPortfolios) {
      final serverPortfolio = serverPortfolios.firstWhere(
        (portfolio) => portfolio.id == localPortfolio.id,
        orElse: () => localPortfolio,
      );
      if (serverPortfolio.updatedAt.isBefore(localPortfolio.updatedAt)) {
        await updatePortfolio(localPortfolio);
      }
    }
  }

  Future<void> syncCategories() async {
    final localCategories = await _localStorage.getCategories();
    final serverCategories = await getCategories();

    // Update local storage with server data
    await _localStorage.saveCategories(serverCategories);

    // Update server with local changes
    for (final localCategory in localCategories) {
      final serverCategory = serverCategories.firstWhere(
        (category) => category.id == localCategory.id,
        orElse: () => localCategory,
      );
      if (serverCategory.createdAt.isBefore(localCategory.createdAt)) {
        await updateCategory(localCategory);
      }
    }
  }

  Future<void> syncData() async {
    await syncIdeas();
    await syncProjects();
    await syncPortfolios();
    await syncCategories();
    await _localStorage.setLastSyncTime(DateTime.now());
  }

  Future<void> _initLocalStorage() async {
    await _localStorage.clear(); // Initialize by clearing any existing data
  }

  Future<List<IdeaModel>> getIdeasByUser(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('ideas')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs.map((doc) => IdeaModel.fromFirestore(doc)).toList();
    } catch (e) {
      print('Error getting ideas by user: $e');
      return [];
    }
  }

  Future<List<ProjectModel>> getProjectsByUser(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('projects')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ProjectModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error getting projects by user: $e');
      return [];
    }
  }

  @override
  Future<Map<String, dynamic>> analyzeIdea(String ideaId) async {
    try {
      final idea = await getIdea(ideaId);
      if (idea == null) throw Exception('Idea not found');
      return {'status': 'success', 'analysis': 'Analysis completed'};
    } catch (e) {
      throw Exception('Failed to analyze idea: $e');
    }
  }

  @override
  Future<List<IdeaModel>> filterByDateRange(
      DateTime start, DateTime end) async {
    final ideas = await getIdeas();
    return ideas
        .where((idea) =>
            idea.createdAt.isAfter(start) && idea.createdAt.isBefore(end))
        .toList();
  }

  @override
  Future<List<IdeaModel>> filterByMetadata(String key, dynamic value) async {
    final ideas = await getIdeas();
    return ideas.where((idea) => idea.metadata[key] == value).toList();
  }

  @override
  Future<List<IdeaModel>> filterByMultipleCriteria({
    IdeaStatus? status,
    List<String>? tags,
    DateTime? startDate,
    DateTime? endDate,
    String? searchTerm,
    Map<String, dynamic>? metadata,
  }) async {
    final ideas = await getIdeas();
    return ideas.where((idea) {
      if (status != null && idea.status != status) return false;
      if (tags != null && !tags.every((tag) => idea.tags.contains(tag))) {
        return false;
      }
      if (startDate != null && idea.createdAt.isBefore(startDate)) return false;
      if (endDate != null && idea.createdAt.isAfter(endDate)) return false;
      if (searchTerm != null &&
          !idea.title.toLowerCase().contains(searchTerm.toLowerCase())) {
        return false;
      }
      if (metadata != null &&
          !metadata.entries
              .every((entry) => idea.metadata[entry.key] == entry.value)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Future<List<IdeaModel>> filterBySearchTerm(String searchTerm) async {
    final ideas = await getIdeas();
    return ideas
        .where((idea) =>
            idea.title.toLowerCase().contains(searchTerm.toLowerCase()) ||
            idea.description.toLowerCase().contains(searchTerm.toLowerCase()))
        .toList();
  }

  @override
  Future<List<IdeaModel>> filterByStatus(IdeaStatus status) async {
    final ideas = await getIdeas();
    return ideas.where((idea) => idea.status == status).toList();
  }

  @override
  Future<List<IdeaModel>> filterByTags(List<String> tags) async {
    final ideas = await getIdeas();
    return ideas
        .where((idea) => tags.every((tag) => idea.tags.contains(tag)))
        .toList();
  }

  @override
  Future<List<IdeaModel>> getIdeasByProject(String projectId) async {
    return getIdeas(projectId);
  }

  @override
  Future<void> updateIdeaPosition(String ideaId, double x, double y) async {
    try {
      final idea = await getIdea(ideaId);
      if (idea == null) throw Exception('Idea not found');
      await updateIdea(idea.copyWith(metadata: {
        ...idea.metadata,
        'position': {'x': x, 'y': y}
      }));
    } catch (e) {
      throw Exception('Failed to update idea position: $e');
    }
  }

  @override
  LocalStorage get localStorage => _localStorage;

  @override
  Future<void> saveIdea(IdeaModel idea) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        print('User not authenticated');
        throw Exception('User not authenticated');
      }

      // Ensure projectId is not empty
      final projectId = idea.projectId ?? 'default';
      final ideaWithProject = idea.copyWith(projectId: projectId);

      // Ensure userId is set
      final ideaWithUserId = ideaWithProject.copyWith(userId: userId);

      print('Saving idea: ${ideaWithUserId.toJson()}');

      // Save to main ideas collection
      await _firestore
          .collection('ideas')
          .doc(ideaWithUserId.id)
          .set(ideaWithUserId.toFirestore());
      print('Saved idea ${ideaWithUserId.id} to main collection');

      // If projectId is not 'default', also save to project's ideas collection
      if (projectId != 'default') {
        try {
          await _firestore
              .collection('projects')
              .doc(projectId)
              .collection('ideas')
              .doc(ideaWithUserId.id)
              .set(ideaWithUserId.toFirestore());
          print(
              'Saved idea ${ideaWithUserId.id} to project $projectId collection');
        } catch (e) {
          print('Error saving to project collection: $e');
          // Continue even if project save fails
        }
      }

      // Update local storage
      try {
        await _localStorage.saveIdea(ideaWithUserId);
        print('Updated local storage with idea ${ideaWithUserId.id}');
      } catch (e) {
        print('Error updating local storage: $e');
        // Continue even if local storage update fails
      }
    } catch (e) {
      print('Error in saveIdea: $e');
      throw Exception('Failed to save idea: $e');
    }
  }

  @override
  Stream<List<IdeaModel>> watchIdeas() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _firestore
        .collection('ideas')
        .where('userId', isEqualTo: userId)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => IdeaModel.fromFirestore(doc)).toList());
  }

  Future<List<ProjectModel>> getRecentProjects({int limit = 3}) async {
    try {
      final userId = currentUserId;
      if (userId == null) return [];

      final snapshot = await _firestore
          .collection('projects')
          .where('userId', isEqualTo: userId)
          .orderBy('updatedAt', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => ProjectModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error getting recent projects: $e');
      return [];
    }
  }

  Future<String> uploadImage(File imageFile, String userId) async {
    try {
      final String fileName =
          '${DateTime.now().millisecondsSinceEpoch}_$userId';
      final Reference ref = _storage.ref().child('portfolio_images/$fileName');
      final UploadTask uploadTask = ref.putFile(imageFile);
      final TaskSnapshot snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      print('Error uploading image: $e');
      rethrow;
    }
  }

  Future<List<String>> uploadMultipleImages(
      List<File> imageFiles, String userId) async {
    try {
      final List<String> urls = [];
      for (final file in imageFiles) {
        final url = await uploadImage(file, userId);
        urls.add(url);
      }
      return urls;
    } catch (e) {
      print('Error uploading multiple images: $e');
      rethrow;
    }
  }

  Future<void> deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (e) {
      print('Error deleting image: $e');
      rethrow;
    }
  }

  Future<List<PortfolioModel>> getSharedPortfolios() async {
    try {
      final snapshot = await _firestore
          .collection('portfolios')
          .where('isShared', isEqualTo: true)
          .orderBy('sharedAt', descending: true)
          .get();
      return snapshot.docs
          .map((doc) => PortfolioModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error getting shared portfolios: $e');
      return [];
    }
  }

  Stream<List<PortfolioModel>> watchSharedPortfolios() {
    try {
      return _firestore
          .collection('portfolios')
          .where('isShared', isEqualTo: true)
          .orderBy('sharedAt', descending: true)
          .snapshots()
          .map((snapshot) {
        print(
            '[watchSharedPortfolios] Found ${snapshot.docs.length} shared portfolios');
        return snapshot.docs
            .map((doc) {
              try {
                final data = doc.data();
                // Ensure sharedAt is set if isShared is true
                if (data['isShared'] == true && data['sharedAt'] == null) {
                  data['sharedAt'] = FieldValue.serverTimestamp();
                  doc.reference.update({'sharedAt': data['sharedAt']});
                }
                return PortfolioModel.fromFirestore(doc);
              } catch (e) {
                print(
                    '[watchSharedPortfolios] Error parsing portfolio ${doc.id}: $e');
                return null;
              }
            })
            .whereType<PortfolioModel>()
            .toList();
      });
    } catch (e) {
      print('[watchSharedPortfolios] Error: $e');
      return Stream.value([]);
    }
  }

  // User operations
  Future<List<Map<String, dynamic>>> getUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      throw Exception('Failed to get users: $e');
    }
  }

  Future<Map<String, dynamic>?> getUser(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();
      if (!doc.exists) return null;
      final data = doc.data()!;
      data['id'] = doc.id;
      return data;
    } catch (e) {
      throw Exception('Failed to get user: $e');
    }
  }
}
