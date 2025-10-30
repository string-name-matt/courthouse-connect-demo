import 'package:cloud_firestore/cloud_firestore.dart';

class ClassModel {
  final String id;
  final String name;
  final String description;
  final List<String> locations;
  final List<String> instructors;
  final String classLogoUrl;
  final bool subRequested;
  final List<dynamic> attendanceTracking;

  ClassModel({
    required this.id,
    required this.name,
    required this.description,
    required this.locations,
    required this.instructors,
    required this.classLogoUrl,
    required this.subRequested,
    required this.attendanceTracking,
  });

  // Factory method to create a ClassModel from a Firestore document
  factory ClassModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClassModel(
      id: doc.id,
      name: data['name'] as String,
      description: data['description'] as String,
      locations: List<String>.from(data['locations'] ?? []),
      instructors: List<String>.from(data['instructors'] ?? []),
      classLogoUrl: data['classLogoUrl'] as String,
      subRequested: data['subRequested'] as bool,
      attendanceTracking: data['attendanceTracking'] as List<dynamic>,
    );
  }

  // Method to convert ClassModel to a map for Firestore updates
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'locations': locations,
      'instructors': instructors,
      'classLogoUrl': classLogoUrl,
      'subRequested': subRequested,
      'attendanceTracking': attendanceTracking,
    };
  }
}
