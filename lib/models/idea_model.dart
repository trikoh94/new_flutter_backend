import 'package:cloud_firestore/cloud_firestore.dart';
import 'idea_implementation.dart';
import 'idea_status.dart';
import 'package:uuid/uuid.dart';

class IdeaModel {
  final String id;
  final String title;
  final String description;
  final String categoryId;
  final String userId;
  final String? projectId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool isArchived;
  final List<String> tags;
  final Map<String, dynamic> metadata;
  final IdeaImplementation? implementation;
  final IdeaStatus status;
  final List<String> images;

  IdeaModel({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.userId,
    this.projectId,
    required this.createdAt,
    this.updatedAt,
    required this.isArchived,
    required this.tags,
    this.metadata = const {},
    this.implementation,
    this.status = IdeaStatus.thought,
    this.images = const [],
  });

  factory IdeaModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    print('Firestore raw data: $data');

    // Helper function to safely parse string lists
    List<String> parseStringList(dynamic value) {
      if (value == null) return [];
      if (value is List) {
        return value.map((e) => e.toString()).toList();
      }
      return [];
    }

    // Helper function to safely parse metadata
    Map<String, dynamic> parseMetadata(dynamic value) {
      if (value == null) return {};
      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
      return {};
    }

    // Helper function to safely parse implementation
    IdeaImplementation? parseImplementation(dynamic value) {
      if (value == null) return null;
      if (value is Map) {
        try {
          return IdeaImplementation.fromMap(Map<String, dynamic>.from(value));
        } catch (e) {
          print('Error parsing implementation: $e');
          return null;
        }
      }
      return null;
    }

    return IdeaModel(
      id: doc.id,
      title: (data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      categoryId: (data['categoryId'] ?? '').toString(),
      userId: (data['userId'] ?? '').toString(),
      projectId: data['projectId']?.toString(),
      createdAt: _parseDateTime(data['createdAt']),
      updatedAt:
          data['updatedAt'] != null ? _parseDateTime(data['updatedAt']) : null,
      isArchived: data['isArchived'] as bool? ?? false,
      tags: parseStringList(data['tags']),
      metadata: parseMetadata(data['metadata']),
      implementation: parseImplementation(data['implementation']),
      status: IdeaStatus.values.firstWhere(
        (e) =>
            e.toString().split('.').last == (data['status'] as String? ?? ''),
        orElse: () => IdeaStatus.thought,
      ),
      images: parseStringList(data['images']),
    );
  }

  factory IdeaModel.fromMap(Map<String, dynamic> map) {
    return IdeaModel(
      id: map['id'] as String? ?? '',
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      categoryId: map['categoryId'] as String? ?? '',
      userId: map['userId'] as String? ?? '',
      projectId: map['projectId'] as String? ?? '',
      createdAt: (map['createdAt'] is String)
          ? DateTime.tryParse(map['createdAt']) ?? DateTime.now()
          : (map['createdAt'] is DateTime)
              ? map['createdAt']
              : DateTime.now(),
      updatedAt: (map['updatedAt'] is String)
          ? DateTime.tryParse(map['updatedAt']) ?? DateTime.now()
          : (map['updatedAt'] is DateTime)
              ? map['updatedAt']
              : DateTime.now(),
      isArchived: map['isArchived'] as bool? ?? false,
      tags: (map['tags'] as List?)?.map((e) => e.toString()).toList() ?? [],
      metadata: (map['metadata'] as Map<String, dynamic>?) ?? {},
      status: IdeaStatus.values.firstWhere(
        (e) => e.toString().split('.').last == (map['status'] as String? ?? ''),
        orElse: () => IdeaStatus.thought,
      ),
      images: (map['images'] as List?)?.map((e) => e.toString()).toList() ?? [],
    );
  }

  Map<String, dynamic> toMap() {
    final map = {
      'id': id,
      'title': title,
      'description': description,
      'categoryId': categoryId,
      'userId': userId,
      'projectId': projectId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isArchived': isArchived,
      'tags': tags,
      'metadata': Map<String, dynamic>.from(metadata),
      'status': status.toString().split('.').last,
      'images': images,
    };

    if (implementation != null) {
      map['implementation'] = implementation!.toMap();
    }

    return map;
  }

  IdeaModel copyWith({
    String? id,
    String? title,
    String? description,
    String? categoryId,
    String? userId,
    String? projectId,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? isArchived,
    List<String>? tags,
    Map<String, dynamic>? metadata,
    IdeaImplementation? implementation,
    IdeaStatus? status,
    List<String>? images,
  }) {
    return IdeaModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      categoryId: categoryId ?? this.categoryId,
      userId: userId ?? this.userId,
      projectId: projectId ?? this.projectId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isArchived: isArchived ?? this.isArchived,
      tags: tags ?? this.tags,
      metadata: metadata ?? this.metadata,
      implementation: implementation ?? this.implementation,
      status: status ?? this.status,
      images: images ?? this.images,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is IdeaModel &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.categoryId == categoryId &&
        other.userId == userId &&
        other.projectId == projectId &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.isArchived == isArchived &&
        other.tags == tags &&
        other.metadata == metadata &&
        other.implementation == implementation &&
        other.status == status &&
        other.images == images;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        title.hashCode ^
        description.hashCode ^
        categoryId.hashCode ^
        userId.hashCode ^
        projectId.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode ^
        isArchived.hashCode ^
        tags.hashCode ^
        metadata.hashCode ^
        implementation.hashCode ^
        status.hashCode ^
        images.hashCode;
  }

  Map<String, dynamic> toFirestore() {
    final data = {
      'title': title,
      'description': description,
      'categoryId': categoryId,
      'userId': userId,
      'projectId': projectId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'isArchived': isArchived,
      'tags': tags,
      'metadata': Map<String, dynamic>.from(metadata),
      'status': status.toString().split('.').last,
      'images': images,
    };

    if (implementation != null) {
      data['implementation'] = implementation!.toMap();
    }

    return data;
  }

  Map<String, dynamic> toJson() {
    final map = {
      'id': id,
      'title': title,
      'description': description,
      'categoryId': categoryId,
      'userId': userId,
      'projectId': projectId,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'isArchived': isArchived,
      'tags': tags,
      'metadata': metadata,
      'status': status.toString().split('.').last,
      'images': images,
    };

    if (implementation != null) {
      map['implementation'] = implementation!.toJson();
    }

    return map;
  }

  factory IdeaModel.fromJson(Map<String, dynamic> json) {
    // Helper function to safely parse string lists
    List<String> parseStringList(dynamic value) {
      if (value == null) return [];
      if (value is List) {
        return value.map((e) => e.toString()).toList();
      }
      return [];
    }

    // Helper function to safely parse metadata
    Map<String, dynamic> parseMetadata(dynamic value) {
      if (value == null) return {};
      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
      return {};
    }

    // Helper function to safely parse implementation
    IdeaImplementation? parseImplementation(dynamic value) {
      if (value == null) return null;
      if (value is Map) {
        try {
          return IdeaImplementation.fromMap(Map<String, dynamic>.from(value));
        } catch (e) {
          print('Error parsing implementation: $e');
          return null;
        }
      }
      return null;
    }

    return IdeaModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      categoryId: (json['categoryId'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      projectId: json['projectId']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      isArchived: json['isArchived'] as bool? ?? false,
      tags: parseStringList(json['tags']),
      metadata: parseMetadata(json['metadata']),
      implementation: parseImplementation(json['implementation']),
      status: IdeaStatus.values.firstWhere(
        (e) =>
            e.toString().split('.').last == (json['status'] as String? ?? ''),
        orElse: () => IdeaStatus.thought,
      ),
      images: parseStringList(json['images']),
    );
  }

  factory IdeaModel.create({
    required String title,
    required String description,
    required String userId,
    String? projectId,
    String categoryId = 'default',
  }) {
    final now = DateTime.now();
    return IdeaModel(
      id: const Uuid().v4(),
      title: title,
      description: description,
      categoryId: categoryId,
      userId: userId,
      projectId: projectId,
      createdAt: now,
      updatedAt: now,
      isArchived: false,
      tags: [],
      metadata: {},
      status: IdeaStatus.thought,
      images: [],
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    } else if (value is String) {
      return DateTime.parse(value);
    } else if (value is DateTime) {
      return value;
    }
    return DateTime.now();
  }
}
