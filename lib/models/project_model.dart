import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';

class ProjectModel {
  final String id;
  final String title;
  final String description;
  final String status;
  final List<String> technologies;
  final String? githubUrl;
  final String? demoUrl;
  final List<String> images;
  final DateTime startDate;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String userId;

  ProjectModel({
    required this.id,
    required this.title,
    required this.description,
    this.status = 'In Progress',
    this.technologies = const [],
    this.githubUrl,
    this.demoUrl,
    this.images = const [],
    DateTime? startDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.userId = '',
  })  : startDate = startDate ?? DateTime(2023, 1, 1),
        createdAt = createdAt ?? DateTime(2023, 1, 1),
        updatedAt = updatedAt ?? DateTime(2023, 1, 1);

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled Project',
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'In Progress',
      technologies: (json['technologies'] is List)
          ? List<String>.from(json['technologies'] ?? [])
          : [],
      githubUrl: json['githubUrl'] as String?,
      demoUrl: json['demoUrl'] as String?,
      images: (json['images'] is List)
          ? List<String>.from(json['images'] ?? [])
          : [],
      startDate: _parseDateTime(json['startDate']),
      createdAt: _parseDateTime(json['createdAt']),
      updatedAt: _parseDateTime(json['updatedAt']),
      userId: json['userId'] as String? ?? '',
    );
  }

  static DateTime _parseDateTime(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) {
      return value.toDate();
    } else if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    } else if (value is DateTime) {
      return value;
    }
    return DateTime.now();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'status': status,
      'technologies': technologies,
      'githubUrl': githubUrl,
      'demoUrl': demoUrl,
      'images': images,
      'startDate': startDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'userId': userId,
    };
  }

  factory ProjectModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return ProjectModel.fromMap(data, doc.id);
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'description': description,
      'status': status ?? 'In Progress',
      'technologies': technologies ?? [],
      'githubUrl': githubUrl,
      'demoUrl': demoUrl,
      'images': images ?? [],
      'startDate':
          startDate.toIso8601String() ?? DateTime.now().toIso8601String(),
      'createdAt':
          createdAt.toIso8601String() ?? DateTime.now().toIso8601String(),
      'updatedAt':
          updatedAt.toIso8601String() ?? DateTime.now().toIso8601String(),
      'userId': userId ?? '',
    };
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'status': status,
      'technologies': technologies,
      'githubUrl': githubUrl,
      'demoUrl': demoUrl,
      'images': images,
      'startDate': startDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'userId': userId,
    };
  }

  factory ProjectModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ProjectModel(
      id: documentId,
      title: map['title']?.toString().trim() ?? 'Untitled Project',
      description: map['description']?.toString().trim() ?? '',
      status: map['status']?.toString() ?? 'In Progress',
      technologies: (map['technologies'] is List)
          ? List<String>.from(map['technologies'] ?? [])
          : [],
      githubUrl: map['githubUrl'] as String?,
      demoUrl: map['demoUrl'] as String?,
      images:
          (map['images'] is List) ? List<String>.from(map['images'] ?? []) : [],
      startDate: _parseDateTime(map['startDate']),
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: _parseDateTime(map['updatedAt']),
      userId: map['userId']?.toString() ?? '',
    );
  }

  static ProjectModel create({
    required String name,
    required String description,
    required String userId,
  }) {
    final now = DateTime.now();
    return ProjectModel(
      id: const Uuid().v4(),
      title: name,
      description: description,
      userId: userId,
      status: 'In Progress',
      technologies: [],
      images: [],
      startDate: now,
      createdAt: now,
      updatedAt: now,
    );
  }

  ProjectModel copyWith({
    String? id,
    String? title,
    String? description,
    String? status,
    List<String>? technologies,
    String? githubUrl,
    String? demoUrl,
    List<String>? images,
    DateTime? startDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? userId,
  }) {
    return ProjectModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      technologies: technologies ?? this.technologies,
      githubUrl: githubUrl ?? this.githubUrl,
      demoUrl: demoUrl ?? this.demoUrl,
      images: images ?? this.images,
      startDate: startDate ?? this.startDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      userId: userId ?? this.userId,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProjectModel &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.status == status &&
        listEquals(other.technologies, technologies) &&
        other.githubUrl == githubUrl &&
        other.demoUrl == demoUrl &&
        listEquals(other.images, images) &&
        other.startDate == startDate &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.userId == userId;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        title.hashCode ^
        description.hashCode ^
        status.hashCode ^
        technologies.hashCode ^
        githubUrl.hashCode ^
        demoUrl.hashCode ^
        images.hashCode ^
        startDate.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode ^
        userId.hashCode;
  }
}
