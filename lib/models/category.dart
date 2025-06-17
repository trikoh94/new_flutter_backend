import 'package:cloud_firestore/cloud_firestore.dart';
import 'idea_model.dart';

class Category {
  final String id;
  final String name;
  final String description;
  final String color;
  final String icon;
  final DateTime createdAt;
  final List<IdeaModel> ideas;

  Category({
    required this.id,
    required this.name,
    required this.description,
    required this.color,
    required this.icon,
    required this.createdAt,
    required this.ideas,
  });

  factory Category.newCategory({
    required String name,
    required String description,
    required String color,
    required String icon,
  }) {
    return Category(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      description: description,
      color: color,
      icon: icon,
      createdAt: DateTime.now(),
      ideas: [],
    );
  }

  Category copyWith({
    String? id,
    String? name,
    String? description,
    String? color,
    String? icon,
    DateTime? createdAt,
    List<IdeaModel>? ideas,
  }) {
    return Category(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      color: color ?? this.color,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
      ideas: ideas ?? this.ideas,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'color': color,
      'icon': icon,
      'createdAt': createdAt.toIso8601String(),
      'ideas': ideas.map((idea) => idea.toMap()).toList(),
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      color: map['color'] ?? '',
      icon: map['icon'] ?? '',
      createdAt:
          DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
      ideas: (map['ideas'] as List)
          .map((idea) => IdeaModel.fromMap(idea))
          .toList(),
    );
  }

  factory Category.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Category(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      color: data['color'] ?? '',
      icon: data['icon'] ?? '',
      createdAt: (data['createdAt'] as Timestamp).toDate(),
      ideas: (data['ideas'] as List)
          .map((idea) => IdeaModel.fromMap(idea))
          .toList(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'color': color,
      'icon': icon,
      'createdAt': Timestamp.fromDate(createdAt),
      'ideas': ideas.map((idea) => idea.toMap()).toList(),
    };
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      color: json['color'] ?? '',
      icon: json['icon'] ?? '',
      createdAt:
          DateTime.parse(json['createdAt'] ?? DateTime.now().toIso8601String()),
      ideas: (json['ideas'] as List)
          .map((idea) => IdeaModel.fromMap(idea))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'color': color,
      'icon': icon,
      'createdAt': createdAt.toIso8601String(),
      'ideas': ideas.map((idea) => idea.toMap()).toList(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Category &&
        other.id == id &&
        other.name == name &&
        other.description == description &&
        other.color == color &&
        other.icon == icon &&
        other.createdAt == createdAt &&
        other.ideas == ideas;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        name.hashCode ^
        description.hashCode ^
        color.hashCode ^
        icon.hashCode ^
        createdAt.hashCode ^
        ideas.hashCode;
  }
}
