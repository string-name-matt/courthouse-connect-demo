// lib/models/form_submission_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class FormSubmission {
  final String id;
  final String formId;
  final String formName;
  final Map<String, dynamic> responses;
  final DateTime submittedAt;
  final SubmittedBy submittedBy;

  FormSubmission({
    required this.id,
    required this.formId,
    required this.formName,
    required this.responses,
    required this.submittedAt,
    required this.submittedBy,
  });

  factory FormSubmission.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return FormSubmission(
      id: doc.id,
      formId: data['formId'] ?? '',
      formName: data['formName'] ?? '',
      responses: Map<String, dynamic>.from(data['responses'] ?? {}),
      submittedAt: (data['submittedAt'] as Timestamp).toDate(),
      submittedBy: SubmittedBy.fromMap(Map<String, dynamic>.from(data['submittedBy'] ?? {})),
    );
  }
}

class SubmittedBy {
  final String email;
  final String firstName;
  final String lastName;
  final String userId;

  SubmittedBy({
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.userId,
  });

  factory SubmittedBy.fromMap(Map<String, dynamic> map) {
    return SubmittedBy(
      email: map['email'] ?? '',
      firstName: map['firstName'] ?? '',
      lastName: map['lastName'] ?? '',
      userId: map['userId'] ?? '',
    );
  }
}
