// lib/features/admin/programs_management/models/program_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class ProgramModel {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String businessId;
  final bool isArchived; // Corrected to properly handle boolean values
  final List<String> schedule; // Could also be a more complex object
  final List<String> managers; // Employee IDs
  final List<String> features; // Enabled features for the program
  final Timestamp createdAt;
  final Timestamp updatedAt;

  ProgramModel({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.businessId,
    required this.isArchived,
    required this.schedule,
    required this.managers,
    required this.features, // Initialize features
    required this.createdAt,
    required this.updatedAt,
  });

  ProgramModel copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    bool? isArchived,
    List<String>? schedule,
    List<String>? managers,
    List<String>? features,
    Timestamp? createdAt,
    Timestamp? updatedAt,
  }) {
    return ProgramModel(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      businessId: businessId,
      isArchived: isArchived ?? this.isArchived,
      schedule: schedule ?? this.schedule,
      managers: managers ?? this.managers,
      features: features ?? this.features,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }


  factory ProgramModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProgramModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      imageUrl: data['imageUrl'] ?? '',
      businessId: data['businessId'] ?? '',
      isArchived: data['isArchived'] ?? false, // Ensure a boolean is returned, default to false
      schedule: List<String>.from(data['schedule'] ?? []),
      managers: List<String>.from(data['managers'] ?? []),
      features: List<String>.from(data['features'] ?? ["teams", "schedules", "participants", "instructors", "events"]), // Default to all features enabled
      createdAt: data['createdAt'] ?? Timestamp.now(),
      updatedAt: data['updatedAt'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'imageUrl': imageUrl,
      'businessId': businessId,
      'isArchived': isArchived, // Ensure it's included in Firestore mapping
      'schedule': schedule,
      'managers': managers,
      'features': features, // Map features field
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}
