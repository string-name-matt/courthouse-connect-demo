import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a card on the HR Board for employee onboarding, updates, etc.
class HrCard {
  final String id;
  final String type; // new_hire | rehire | wage_update | tech_request
  final String status; // intake | review | docs | complete
  final String? employeeId; // Reference to user doc (null for new hires not yet created)
  final String? employeeName; // Stored directly for display (denormalized)
  final String? employeeEmail; // Stored directly for display (denormalized)
  final String createdByUserId;
  final List<String> assignees; // User IDs of assigned HR/admin
  final String? club;
  final String? position;
  final String? effectiveDate; // String date (e.g. "2025-09-30")
  final String? wageSummary; // Free text describing wage details
  final bool membershipEligible;
  final String? supervisorEmail;
  final String? shifts; // Free text describing shift schedule
  final bool keysIssued;
  final bool needsSignature;
  final bool techRequest;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int activityCount; // Count of status changes
  final int commentCount;
  final List<String> searchIndex; // Normalized strings for fast client filtering

  HrCard({
    required this.id,
    required this.type,
    required this.status,
    this.employeeId,
    this.employeeName,
    this.employeeEmail,
    required this.createdByUserId,
    this.assignees = const [],
    this.club,
    this.position,
    this.effectiveDate,
    this.wageSummary,
    this.membershipEligible = false,
    this.supervisorEmail,
    this.shifts,
    this.keysIssued = false,
    this.needsSignature = false,
    this.techRequest = false,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.activityCount = 0,
    this.commentCount = 0,
    this.searchIndex = const [],
  });

  // Build search index from searchable fields
  static List<String> buildSearchIndex({
    String? employeeName,
    String? email,
    String? position,
    String? club,
    String? wageSummary,
    String? notes,
    String? supervisorEmail,
  }) {
    final terms = <String>[];

    void addTerm(String? value) {
      if (value != null && value.isNotEmpty) {
        terms.add(value.toLowerCase().trim());
      }
    }

    addTerm(employeeName);
    addTerm(email);
    addTerm(position);
    addTerm(club);
    addTerm(wageSummary);
    addTerm(notes);
    addTerm(supervisorEmail);

    return terms;
  }

  factory HrCard.fromMap(String id, Map<String, dynamic> data) {
    return HrCard(
      id: id,
      type: data['type'] ?? 'new_hire',
      status: data['status'] ?? 'intake',
      employeeId: data['employeeId'],
      employeeName: data['employeeName'],
      employeeEmail: data['employeeEmail'],
      createdByUserId: data['createdByUserId'] ?? '',
      assignees: (data['assignees'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      club: data['club'],
      position: data['position'],
      effectiveDate: data['effectiveDate'],
      wageSummary: data['wageSummary'],
      membershipEligible: data['membershipEligible'] ?? false,
      supervisorEmail: data['supervisorEmail'],
      shifts: data['shifts'],
      keysIssued: data['keysIssued'] ?? false,
      needsSignature: data['needsSignature'] ?? false,
      techRequest: data['techRequest'] ?? false,
      notes: data['notes'],
      createdAt: _parseTimestamp(data['createdAt']) ?? DateTime.now(),
      updatedAt: _parseTimestamp(data['updatedAt']) ?? DateTime.now(),
      activityCount: data['activityCount'] ?? 0,
      commentCount: data['commentCount'] ?? 0,
      searchIndex: (data['searchIndex'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'status': status,
      'employeeId': employeeId,
      'employeeName': employeeName,
      'employeeEmail': employeeEmail,
      'createdByUserId': createdByUserId,
      'assignees': assignees,
      'club': club,
      'position': position,
      'effectiveDate': effectiveDate,
      'wageSummary': wageSummary,
      'membershipEligible': membershipEligible,
      'supervisorEmail': supervisorEmail,
      'shifts': shifts,
      'keysIssued': keysIssued,
      'needsSignature': needsSignature,
      'techRequest': techRequest,
      'notes': notes,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'activityCount': activityCount,
      'commentCount': commentCount,
      'searchIndex': searchIndex,
    };
  }

  HrCard copyWith({
    String? id,
    String? type,
    String? status,
    String? employeeId,
    String? employeeName,
    String? employeeEmail,
    String? createdByUserId,
    List<String>? assignees,
    String? club,
    String? position,
    String? effectiveDate,
    String? wageSummary,
    bool? membershipEligible,
    String? supervisorEmail,
    String? shifts,
    bool? keysIssued,
    bool? needsSignature,
    bool? techRequest,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? activityCount,
    int? commentCount,
    List<String>? searchIndex,
  }) {
    return HrCard(
      id: id ?? this.id,
      type: type ?? this.type,
      status: status ?? this.status,
      employeeId: employeeId ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      employeeEmail: employeeEmail ?? this.employeeEmail,
      createdByUserId: createdByUserId ?? this.createdByUserId,
      assignees: assignees ?? this.assignees,
      club: club ?? this.club,
      position: position ?? this.position,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      wageSummary: wageSummary ?? this.wageSummary,
      membershipEligible: membershipEligible ?? this.membershipEligible,
      supervisorEmail: supervisorEmail ?? this.supervisorEmail,
      shifts: shifts ?? this.shifts,
      keysIssued: keysIssued ?? this.keysIssued,
      needsSignature: needsSignature ?? this.needsSignature,
      techRequest: techRequest ?? this.techRequest,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      activityCount: activityCount ?? this.activityCount,
      commentCount: commentCount ?? this.commentCount,
      searchIndex: searchIndex ?? this.searchIndex,
    );
  }

  static DateTime? _parseTimestamp(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) {
      try {
        return DateTime.parse(raw);
      } catch (_) {
        return null;
      }
    }
    return null;
  }
}

/// Represents a comment on an HR card
class HrComment {
  final String id;
  final String cardId;
  final String userId;
  final String text;
  final DateTime createdAt;

  HrComment({
    required this.id,
    required this.cardId,
    required this.userId,
    required this.text,
    required this.createdAt,
  });

  factory HrComment.fromMap(String id, Map<String, dynamic> data) {
    return HrComment(
      id: id,
      cardId: data['cardId'] ?? '',
      userId: data['userId'] ?? '',
      text: data['text'] ?? '',
      createdAt: HrCard._parseTimestamp(data['createdAt']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cardId': cardId,
      'userId': userId,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
