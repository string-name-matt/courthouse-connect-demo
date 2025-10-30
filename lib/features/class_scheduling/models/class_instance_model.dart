// lib/models/class_instance_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum ClassInstanceStatus { upcoming, needs_count, completed, sub_pending }

class ClassInstanceModel {
  final String id;
  final String classId;
  final DateTime? startTime;
  final DateTime? endTime;
  final String? location;
  final String? instructor;
  final List<dynamic> attendance;
  final bool subRequested;
  final int? classCount;
  final String? subRequestedBy;
  final ClassInstanceStatus status;
  final String? recurringRuleId; // New field

  ClassInstanceModel({
    required this.id,
    required this.classId,
    this.startTime,
    this.endTime,
    this.location,
    this.instructor,
    required this.attendance,
    required this.subRequested,
    this.classCount,
    this.subRequestedBy,
    required this.status,
    this.recurringRuleId,
  });

  factory ClassInstanceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ClassInstanceModel(
      id: doc.id,
      classId: data['classId'] as String,
      startTime: data['startTime'] != null
          ? (data['startTime'] as Timestamp).toDate()
          : null,
      endTime: data['endTime'] != null
          ? (data['endTime'] as Timestamp).toDate()
          : null,
      location: data['location'] as String?,
      instructor: data['instructor'] as String?,
      attendance: List<dynamic>.from(data['attendance'] ?? []),
      subRequested: data['subRequested'] as bool,
      classCount: data['classCount'] as int?,
      subRequestedBy: data['subRequestedBy'] as String?,
      status: ClassInstanceStatus.values.firstWhere(
        (e) => e.toString() == 'ClassInstanceStatus.${data['status']}',
        orElse: () => ClassInstanceStatus.upcoming,
      ),
      recurringRuleId: data['recurringRuleId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'classId': classId,
      'startTime': startTime != null ? Timestamp.fromDate(startTime!) : null,
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'location': location,
      'instructor': instructor,
      'attendance': attendance,
      'subRequested': subRequested,
      'classCount': classCount,
      'subRequestedBy': subRequestedBy,
      'status': status.toString().split('.').last,
      'recurringRuleId': recurringRuleId,
    };
  }
}
