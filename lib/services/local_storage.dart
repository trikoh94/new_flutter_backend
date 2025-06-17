import '../models/category.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/project_model.dart';
import '../models/idea_model.dart';
import 'package:path_provider/path_provider.dart';
import '../models/portfolio_model.dart';

import '../models/idea_status.dart';

class LocalStorage {
  static LocalStorage? _instance;
  late SharedPreferences _prefs;
  static const int _maxDataSize = 1024 * 1024; // 1MB limit

  LocalStorage._();

  static Future<LocalStorage> get instance async {
    if (_instance == null) {
      _instance = LocalStorage._();
      await _instance!._init();
    }
    return _instance!;
  }

  Future<void> _init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (e) {
      throw Exception('Failed to initialize SharedPreferences: $e');
    }
  }

  // Helper method to safely encode data
  String _safeEncode(dynamic data) {
    try {
      final encoded = jsonEncode(data);
      if (encoded.length > _maxDataSize) {
        throw Exception(
            'Data size exceeds maximum limit of $_maxDataSize bytes');
      }
      return encoded;
    } catch (e) {
      throw Exception('Failed to encode data: $e');
    }
  }

  // Helper method to safely decode data
  T _safeDecode<T>(String? jsonString, T Function(List<dynamic>) fromJson) {
    try {
      if (jsonString == null) return fromJson([]);
      final decoded = jsonDecode(jsonString) as List<dynamic>;
      return fromJson(decoded);
    } catch (e) {
      throw Exception('Failed to decode data: $e');
    }
  }

  // Portfolio methods
  Future<void> savePortfolios(List<PortfolioModel> portfolios) async {
    try {
      final encoded = _safeEncode(portfolios.map((p) => p.toMap()).toList());
      await _prefs.setString('portfolios', encoded);
    } catch (e) {
      throw Exception('Failed to save portfolios: $e');
    }
  }

  Future<List<PortfolioModel>> getPortfolios() async {
    try {
      final portfoliosJson = _prefs.getString('portfolios');
      return _safeDecode<List<PortfolioModel>>(
        portfoliosJson,
        (list) => list.map((p) => PortfolioModel.fromMap(p)).toList(),
      );
    } catch (e) {
      print('Error getting portfolios: $e');
      return [];
    }
  }

  // Project methods
  Future<void> saveProjects(List<ProjectModel> projects) async {
    try {
      final encoded = _safeEncode(projects.map((p) => p.toMap()).toList());
      await _prefs.setString('projects', encoded);
    } catch (e) {
      throw Exception('Failed to save projects: $e');
    }
  }

  Future<List<ProjectModel>> getProjects() async {
    try {
      final projectsJson = _prefs.getString('projects');
      return _safeDecode<List<ProjectModel>>(
        projectsJson,
        (list) => list
            .map((p) => ProjectModel.fromMap(p, p['id'] as String))
            .toList(),
      );
    } catch (e) {
      print('Error getting projects: $e');
      return [];
    }
  }

  Future<void> saveProject(ProjectModel project) async {
    try {
      final projects = await getProjects();
      final index = projects.indexWhere((p) => p.id == project.id);
      if (index != -1) {
        projects[index] = project;
      } else {
        projects.add(project);
      }
      await saveProjects(projects);
    } catch (e) {
      throw Exception('Failed to save project: $e');
    }
  }

  // Idea methods
  Future<IdeaModel?> getIdea(String id) async {
    try {
      final ideas = await getIdeas();
      return ideas.firstWhere(
        (i) => i.id == id,
        orElse: () => throw Exception('Idea not found'),
      );
    } catch (e) {
      print('Error getting idea: $e');
      return null;
    }
  }

  Future<void> saveIdea(IdeaModel idea) async {
    try {
      final ideas = await getIdeas();
      final index = ideas.indexWhere((i) => i.id == idea.id);
      if (index != -1) {
        ideas[index] = idea;
      } else {
        ideas.add(idea);
      }
      await saveIdeas(ideas);
    } catch (e) {
      throw Exception('Failed to save idea: $e');
    }
  }

  Future<void> updateIdea(IdeaModel idea) async {
    await saveIdea(idea);
  }

  Future<void> deleteIdea(String id) async {
    try {
      final ideas = await getIdeas();
      ideas.removeWhere((i) => i.id == id);
      await saveIdeas(ideas);
    } catch (e) {
      throw Exception('Failed to delete idea: $e');
    }
  }

  Stream<List<IdeaModel>> watchIdeas() async* {
    while (true) {
      try {
        yield await getIdeas();
        await Future.delayed(const Duration(seconds: 1));
      } catch (e) {
        print('Error watching ideas: $e');
        yield [];
      }
    }
  }

  Future<List<IdeaModel>> getIdeasByProject(String projectId) async {
    try {
      final ideas = await getIdeas();
      return ideas.where((idea) => idea.projectId == projectId).toList();
    } catch (e) {
      print('Error getting ideas by project: $e');
      return [];
    }
  }

  Future<List<IdeaModel>> getRecentIdeas({int limit = 10}) async {
    try {
      final ideas = await getIdeas();
      ideas.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return ideas.take(limit).toList();
    } catch (e) {
      print('Error getting recent ideas: $e');
      return [];
    }
  }

  Future<List<IdeaModel>> getSharedIdeas() async {
    try {
      final ideas = await getIdeas();
      return ideas.where((idea) => idea.metadata['isShared'] == true).toList();
    } catch (e) {
      print('Error getting shared ideas: $e');
      return [];
    }
  }

  Future<void> updateIdeaPosition(String ideaId, double x, double y) async {
    try {
      final idea = await getIdea(ideaId);
      if (idea != null) {
        final updatedIdea = idea.copyWith(
          metadata: {
            ...idea.metadata,
            'x': x,
            'y': y,
          },
        );
        await saveIdea(updatedIdea);
      }
    } catch (e) {
      throw Exception('Failed to update idea position: $e');
    }
  }

  Future<Map<String, dynamic>> analyzeIdea(String ideaId) async {
    try {
      final idea = await getIdea(ideaId);
      if (idea == null) {
        throw Exception('Idea not found');
      }
      return {
        'title': idea.title,
        'description': idea.description,
        'createdAt': idea.createdAt,
        'updatedAt': idea.updatedAt,
        'isAIGenerated': idea.metadata['isAIGenerated'] ?? false,
      };
    } catch (e) {
      throw Exception('Failed to analyze idea: $e');
    }
  }

  // General methods
  Future<void> setString(String key, String value) async {
    try {
      if (value.length > _maxDataSize) {
        throw Exception(
            'Data size exceeds maximum limit of $_maxDataSize bytes');
      }
      await _prefs.setString(key, value);
    } catch (e) {
      throw Exception('Failed to set string: $e');
    }
  }

  Future<String?> getString(String key) async {
    try {
      return _prefs.getString(key);
    } catch (e) {
      print('Error getting string: $e');
      return null;
    }
  }

  Future<void> setBool(String key, bool value) async {
    try {
      await _prefs.setBool(key, value);
    } catch (e) {
      throw Exception('Failed to set bool: $e');
    }
  }

  Future<bool?> getBool(String key) async {
    try {
      return _prefs.getBool(key);
    } catch (e) {
      print('Error getting bool: $e');
      return null;
    }
  }

  Future<void> remove(String key) async {
    try {
      await _prefs.remove(key);
    } catch (e) {
      throw Exception('Failed to remove key: $e');
    }
  }

  Future<void> clear() async {
    try {
      await _prefs.clear();
    } catch (e) {
      throw Exception('Failed to clear storage: $e');
    }
  }

  // Ideas
  Future<void> saveIdeas(List<IdeaModel> ideas) async {
    try {
      // Filter out any null values and ensure all ideas are valid
      final filtered =
          ideas.where((idea) => idea.id.isNotEmpty).toList();
      if (filtered.isEmpty) {
        throw Exception('No valid ideas to save');
      }
      final encoded =
          _safeEncode(filtered.map((idea) => idea.toMap()).toList());
      await _prefs.setString('ideas', encoded);
    } catch (e) {
      print('Error saving ideas: $e');
      throw Exception('Failed to save ideas: $e');
    }
  }

  Future<List<IdeaModel>> getIdeas() async {
    try {
      final ideasJson = _prefs.getString('ideas');
      return _safeDecode<List<IdeaModel>>(
        ideasJson,
        (list) => list.map((map) => IdeaModel.fromMap(map)).toList(),
      );
    } catch (e) {
      print('Error getting ideas: $e');
      return [];
    }
  }

  // Categories
  Future<void> saveCategories(List<Category> categories) async {
    try {
      final encoded =
          _safeEncode(categories.map((category) => category.toMap()).toList());
      await _prefs.setString('categories', encoded);
    } catch (e) {
      throw Exception('Failed to save categories: $e');
    }
  }

  Future<List<Category>> getCategories() async {
    try {
      final categoriesJson = _prefs.getString('categories');
      return _safeDecode<List<Category>>(
        categoriesJson,
        (list) => list.map((map) => Category.fromMap(map)).toList(),
      );
    } catch (e) {
      print('Error getting categories: $e');
      return [];
    }
  }

  // Sync status
  Future<void> setLastSyncTime(DateTime time) async {
    try {
      await _prefs.setString('last_sync_time', time.toIso8601String());
    } catch (e) {
      throw Exception('Failed to set last sync time: $e');
    }
  }

  Future<DateTime?> getLastSyncTime() async {
    try {
      final timeString = _prefs.getString('last_sync_time');
      if (timeString == null) return null;
      return DateTime.parse(timeString);
    } catch (e) {
      print('Error getting last sync time: $e');
      return null;
    }
  }

  Future<String?> getLastRequestTime() async {
    return _prefs.getString('last_request_time');
  }

  Future<void> setLastRequestTime(String time) async {
    await _prefs.setString('last_request_time', time);
  }
}
