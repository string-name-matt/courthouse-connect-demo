import 'package:cloud_firestore/cloud_firestore.dart';

class InstructorModel {
  final String email;
  final String firstName;
  final String lastName;
  final List<String> classesTaught;
  final bool isInstructor;
  final String? profilePictureUrl;

  InstructorModel({
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.classesTaught,
    required this.isInstructor,
    this.profilePictureUrl,
  });

  // Factory method to create an InstructorModel from a Firestore document
  factory InstructorModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return InstructorModel(
      email: doc.id,
      // Assuming email is the document ID
      firstName: data['firstName'] as String,
      lastName: data['lastName'] as String,
      classesTaught: List<String>.from(data['classesTaught'] ?? []),
      isInstructor: data['isInstructor'] as bool,
      profilePictureUrl: data['profilePictureUrl'] as String?,
    );
  }

  // Method to convert InstructorModel to a map for Firestore updates
  Map<String, dynamic> toMap() {
    return {
      'firstName': firstName,
      'lastName': lastName,
      'isInstructor': isInstructor,
      'profilePictureUrl': profilePictureUrl,
      'classesTaught': classesTaught,
    };
  }
}
