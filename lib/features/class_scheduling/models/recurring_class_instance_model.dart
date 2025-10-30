// lib/models/recurring_class_instance_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class RecurringClassInstanceModel {
  final String id;
  final String classId;
  final String startTime; // Stored as "HH:MM AM/PM"
  final String endTime; // Stored as "HH:MM AM/PM"
  final String? location;
  final String? instructor;
  final List<String> daysOfWeek;
  final DateTime startDate;
  final DateTime? endDate;

  RecurringClassInstanceModel({
    required this.id,
    required this.classId,
    required this.startTime,
    required this.endTime,
    this.location,
    this.instructor,
    required this.daysOfWeek,
    required this.startDate,
    this.endDate,
  });

  factory RecurringClassInstanceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RecurringClassInstanceModel(
      id: doc.id,
      classId: data['classId'] as String,
      startTime: data['startTime'] as String,
      endTime: data['endTime'] as String,
      location: data['location'] as String?,
      instructor: data['instructor'] as String?,
      daysOfWeek: List<String>.from(data['daysOfWeek'] ?? []),
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: data['endDate'] != null
          ? (data['endDate'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'classId': classId,
      'startTime': startTime,
      'endTime': endTime,
      'location': location,
      'instructor': instructor,
      'daysOfWeek': daysOfWeek,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
    };
  }
}
