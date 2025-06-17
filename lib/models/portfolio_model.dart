import 'package:cloud_firestore/cloud_firestore.dart';
import 'section.dart';

class PortfolioModel {
  final String id;
  final String title;
  final String description;
  final List<Section> sections;
  final List<String> images;
  final DateTime updatedAt;
  final DateTime createdAt;
  final String userId;
  final List<String> projectIds;
  final Map<String, dynamic> metadata;
  final bool isShared;
  final DateTime? sharedAt;
  final int likes;
  final List<String> likedBy;
  final List<Map<String, dynamic>> comments;
  final List<String> technologies;
  final List<String> links;
  final String type; // 'draft', 'manual', 'ai'
  final String status; // 'Draft', 'Completed', 'AI Generated'
  final Map<String, dynamic>? feedback;
  final String? rawFeedback;
  final bool isPublic;

  const PortfolioModel({
    required this.id,
    required this.title,
    required this.description,
    required this.sections,
    this.images = const [],
    required this.updatedAt,
    required this.createdAt,
    required this.userId,
    required this.projectIds,
    required this.metadata,
    this.isShared = false,
    this.sharedAt,
    this.likes = 0,
    this.likedBy = const [],
    this.comments = const [],
    this.technologies = const [],
    this.links = const [],
    this.type = 'draft',
    this.status = 'Draft',
    this.feedback,
    this.rawFeedback,
    this.isPublic = false,
  });

  factory PortfolioModel.fromFirestore(DocumentSnapshot doc, {String? userId}) {
    final data = doc.data() as Map<String, dynamic>;
    return PortfolioModel(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      sections: (data['sections'] is List)
          ? (data['sections'] as List)
              .map((e) {
                if (e is Map<String, dynamic>) {
                  return Section.fromJson(e);
                } else if (e is String) {
                  return Section(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: e,
                    content: '',
                    type: 'text',
                  );
                }
                return null;
              })
              .whereType<Section>()
              .toList()
          : [],
      images: (data['images'] is List)
          ? List<String>.from(data['images'] ?? [])
          : [],
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      userId: userId ?? data['userId'] ?? '',
      projectIds: (data['projectIds'] is List)
          ? List<String>.from(data['projectIds'] ?? [])
          : [],
      metadata: Map<String, dynamic>.from(data['metadata'] ?? {}),
      isShared: data['isShared'] ?? false,
      sharedAt: (data['sharedAt'] as Timestamp?)?.toDate(),
      likes: data['likes'] ?? 0,
      likedBy: (data['likedBy'] is List)
          ? List<String>.from(data['likedBy'] ?? [])
          : [],
      comments: (data['comments'] is List)
          ? List<Map<String, dynamic>>.from(data['comments'] ?? [])
          : [],
      technologies: (data['technologies'] is List)
          ? List<String>.from(data['technologies'] ?? [])
          : [],
      links:
          (data['links'] is List) ? List<String>.from(data['links'] ?? []) : [],
      type: data['type'] ?? 'draft',
      status: data['status'] ?? 'Draft',
      feedback: data['feedback'] != null
          ? Map<String, dynamic>.from(data['feedback'])
          : null,
      rawFeedback: data['rawFeedback'] as String?,
      isPublic: data['isPublic'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'sections': sections
          .map((section) => {
                'id': section.id,
                'title': section.title,
                'content': section.content,
                'type': section.type,
              })
          .toList(),
      'userId': userId,
      'projectIds': projectIds,
      'metadata': metadata,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'isShared': isShared,
      'sharedAt': sharedAt != null ? Timestamp.fromDate(sharedAt!) : null,
      'likes': likes,
      'likedBy': likedBy,
      'comments': comments,
      'technologies': technologies,
      'images': images,
      'links': links,
      'type': type,
      'status': status,
      'feedback': feedback,
      'rawFeedback': rawFeedback,
      'isPublic': isPublic,
    };
  }

  PortfolioModel copyWith({
    String? id,
    String? title,
    String? description,
    List<Section>? sections,
    List<String>? images,
    DateTime? updatedAt,
    DateTime? createdAt,
    String? userId,
    List<String>? projectIds,
    Map<String, dynamic>? metadata,
    bool? isShared,
    DateTime? sharedAt,
    int? likes,
    List<String>? likedBy,
    List<Map<String, dynamic>>? comments,
    List<String>? technologies,
    List<String>? links,
    String? type,
    String? status,
    Map<String, dynamic>? feedback,
    String? rawFeedback,
    bool? isPublic,
  }) {
    return PortfolioModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      sections: sections ?? this.sections,
      images: images ?? this.images,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
      userId: userId ?? this.userId,
      projectIds: projectIds ?? this.projectIds,
      metadata: metadata ?? this.metadata,
      isShared: isShared ?? this.isShared,
      sharedAt: sharedAt ?? this.sharedAt,
      likes: likes ?? this.likes,
      likedBy: likedBy ?? this.likedBy,
      comments: comments ?? this.comments,
      technologies: technologies ?? this.technologies,
      links: links ?? this.links,
      type: type ?? this.type,
      status: status ?? this.status,
      feedback: feedback ?? this.feedback,
      rawFeedback: rawFeedback ?? this.rawFeedback,
      isPublic: isPublic ?? this.isPublic,
    );
  }

  // Validation methods
  bool isValid() {
    return title.isNotEmpty &&
        description.isNotEmpty &&
        userId.isNotEmpty &&
        projectIds.isNotEmpty;
  }

  // Helper methods
  PortfolioModel addProject(String projectId) {
    if (projectIds.contains(projectId)) return this;
    return copyWith(
      projectIds: [...projectIds, projectId],
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel removeProject(String projectId) {
    return copyWith(
      projectIds: projectIds.where((id) => id != projectId).toList(),
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel addTechnology(String technology) {
    if (technologies.contains(technology)) return this;
    return copyWith(
      technologies: [...technologies, technology],
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel removeTechnology(String technology) {
    return copyWith(
      technologies: technologies.where((t) => t != technology).toList(),
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel addImage(String imageUrl) {
    if (images.contains(imageUrl)) return this;
    return copyWith(
      images: [...images, imageUrl],
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel removeImage(String imageUrl) {
    return copyWith(
      images: images.where((url) => url != imageUrl).toList(),
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel addLink(String link) {
    if (links.contains(link)) return this;
    return copyWith(
      links: [...links, link],
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel removeLink(String link) {
    return copyWith(
      links: links.where((l) => l != link).toList(),
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel addComment(Map<String, dynamic> comment) {
    return copyWith(
      comments: [...comments, comment],
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel like(String userId) {
    if (likedBy.contains(userId)) return this;
    return copyWith(
      likes: likes + 1,
      likedBy: [...likedBy, userId],
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel unlike(String userId) {
    if (!likedBy.contains(userId)) return this;
    return copyWith(
      likes: likes - 1,
      likedBy: likedBy.where((id) => id != userId).toList(),
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel share() {
    return copyWith(
      isShared: true,
      sharedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  PortfolioModel unshare() {
    return copyWith(
      isShared: false,
      sharedAt: null,
      updatedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'userId': userId,
      'projectIds': projectIds,
      'metadata': metadata,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'isShared': isShared,
      'sharedAt': sharedAt?.toIso8601String(),
      'likes': likes,
      'likedBy': likedBy,
      'comments': comments,
      'technologies': technologies,
      'images': images,
      'links': links,
      'type': type,
      'status': status,
      'feedback': feedback,
      'rawFeedback': rawFeedback,
      'isPublic': isPublic,
      'sections': sections
          .map((section) => {
                'id': section.id,
                'title': section.title,
                'content': section.content,
                'type': section.type,
              })
          .toList(),
    };
  }

  factory PortfolioModel.fromMap(Map<String, dynamic> map) {
    final List<Section> parsedSections = (() {
      final raw = map['sections'];
      if (raw is List) {
        return raw
            .map((e) {
              if (e is Map<String, dynamic>) {
                return Section.fromJson(e);
              } else if (e is String) {
                return Section(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: e,
                  content: '',
                  type: 'text',
                );
              }
              return null;
            })
            .whereType<Section>()
            .toList();
      } else if (raw is Map) {
        // Map<String, dynamic> 구조일 때 (creative 톤 등)
        return raw.entries
            .map((entry) => Section(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  title: entry.key.toString(),
                  content: entry.value?.toString() ?? '',
                  type: 'ai',
                ))
            .toList();
      }
      return <Section>[];
    })();

    return PortfolioModel(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      sections: parsedSections,
      userId: map['userId'] as String,
      projectIds: List<String>.from(map['projectIds'] as List<dynamic>),
      metadata: Map<String, dynamic>.from(map['metadata'] as Map),
      createdAt: DateTime.parse(map['createdAt'] as String),
      updatedAt: DateTime.parse(map['updatedAt'] as String),
      isShared: map['isShared'] as bool? ?? false,
      sharedAt: map['sharedAt'] != null
          ? DateTime.parse(map['sharedAt'] as String)
          : null,
      likes: map['likes'] as int? ?? 0,
      likedBy: List<String>.from(map['likedBy'] ?? []),
      comments: List<Map<String, dynamic>>.from(map['comments'] ?? []),
      technologies: List<String>.from(map['technologies'] ?? []),
      images: List<String>.from(map['images'] ?? []),
      links: List<String>.from(map['links'] ?? []),
      type: map['type'] ?? 'draft',
      status: map['status'] ?? 'Draft',
      feedback: map['feedback'] != null
          ? Map<String, dynamic>.from(map['feedback'])
          : null,
      rawFeedback: map['rawFeedback'] as String?,
      isPublic: map['isPublic'] as bool? ?? false,
    );
  }

  String _formatFeedbackKey(String key) {
    // 예쁘게 변환 (예: professionalImpact → Professional Impact)
    return key
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .replaceAll('_', ' ')
        .replaceFirstMapped(RegExp(r'^[a-z]'), (m) => m[0]!.toUpperCase());
  }
}
