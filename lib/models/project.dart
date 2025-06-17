import 'package:cloud_firestore/cloud_firestore.dart';

class Project {
  final String id;
  final String title;
  final String? description;
  final String userId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String status;
  final List<String> tags;
  final bool isArchived;

  Project({
    required this.id,
    required this.title,
    this.description,
    required this.userId,
    required this.createdAt,
    required this.updatedAt,
    this.status = 'active',
    this.tags = const [],
    this.isArchived = false,
  });

  factory Project.fromMap(Map<String, dynamic> map, {required String id}) {
    return Project(
      id: id,
      title: map['title'] ?? '',
      description: map['description'],
      userId: map['userId'] ?? '',
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
      status: map['status'] ?? 'active',
      tags: List<String>.from(map['tags'] ?? []),
      isArchived: map['isArchived'] ?? false,
    );
  }

  factory Project.fromFirestore(DocumentSnapshot doc) {
    return Project.fromMap(doc.data() as Map<String, dynamic>, id: doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'userId': userId,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'status': status,
      'tags': tags,
      'isArchived': isArchived,
    };
  }

  Project copyWith({
    String? title,
    String? description,
    String? userId,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? status,
    List<String>? tags,
    bool? isArchived,
  }) {
    return Project(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      status: status ?? this.status,
      tags: tags ?? this.tags,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}
