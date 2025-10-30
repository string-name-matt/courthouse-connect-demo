// lib/models/help_category_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class HelpCategory {
  final String id;
  final String name;
  final String? parentCategoryId; // null if it's a top-level category
  final int order;
  final Timestamp createdAt;
  final Timestamp updatedAt;

  HelpCategory({
    required this.id,
    required this.name,
    this.parentCategoryId,
    required this.order,
    required this.createdAt,
    required this.updatedAt,
  });

  factory HelpCategory.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return HelpCategory(
      id: doc.id,
      name: data['name'] ?? '',
      parentCategoryId: data['parentCategoryId'],
      order: data['order'] ?? 999,
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'parentCategoryId': parentCategoryId,
      'order': order,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  /// Creates a copy with any fields replaced by provided values
  HelpCategory copyWith({
    String? name,
    String? parentCategoryId,
    int? order,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return HelpCategory(
      id: id,
      // remains the same
      name: name ?? this.name,
      parentCategoryId: parentCategoryId ?? this.parentCategoryId,
      order: order ?? this.order,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
