import 'package:cloud_firestore/cloud_firestore.dart';

class DeveloperTask {
  final String id;
  final String title;
  final String description;
  final String status; // backlog | in_progress | review | qa | blocked | done
  final String priority; // low | medium | high | critical
  final List<String> tags;
  final List<String> assignees; // Names or emails for quick display
  final List<String> watchers;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? dueDate;
  final String? githubUrl;
  final String? designUrl;
  final String? relatedTicket;
  final int activityCount;
  final int commentCount;
  final List<String> searchIndex;

  DeveloperTask({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    this.tags = const [],
    this.assignees = const [],
    this.watchers = const [],
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.dueDate,
    this.githubUrl,
    this.designUrl,
    this.relatedTicket,
    this.activityCount = 0,
    this.commentCount = 0,
    this.searchIndex = const [],
  });

  static List<String> buildSearchIndex({
    required String title,
    required String description,
    String? priority,
    List<String>? tags,
    List<String>? assignees,
    String? relatedTicket,
  }) {
    final terms = <String>[];

    void addTerm(String? value) {
      if (value != null && value.trim().isNotEmpty) {
        terms.add(value.toLowerCase().trim());
      }
    }

    addTerm(title);
    addTerm(description);
    addTerm(priority);
    addTerm(relatedTicket);

    for (final tag in tags ?? const <String>[]) {
      addTerm(tag);
    }
    for (final assignee in assignees ?? const <String>[]) {
      addTerm(assignee);
    }

    return terms;
  }

  factory DeveloperTask.fromMap(String id, Map<String, dynamic> data) {
    return DeveloperTask(
      id: id,
      title: data['title'] ?? 'Untitled Task',
      description: data['description'] ?? '',
      status: data['status'] ?? 'backlog',
      priority: data['priority'] ?? 'medium',
      tags: (data['tags'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      assignees: (data['assignees'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      watchers: (data['watchers'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      createdBy: data['createdBy'] ?? '',
      createdAt: _parseTimestamp(data['createdAt']) ?? DateTime.now(),
      updatedAt: _parseTimestamp(data['updatedAt']) ?? DateTime.now(),
      dueDate: _parseTimestamp(data['dueDate']),
      githubUrl: data['githubUrl'],
      designUrl: data['designUrl'],
      relatedTicket: data['relatedTicket'],
      activityCount: data['activityCount'] ?? 0,
      commentCount: data['commentCount'] ?? 0,
      searchIndex: (data['searchIndex'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'status': status,
      'priority': priority,
      'tags': tags,
      'assignees': assignees,
      'watchers': watchers,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'githubUrl': githubUrl,
      'designUrl': designUrl,
      'relatedTicket': relatedTicket,
      'activityCount': activityCount,
      'commentCount': commentCount,
      'searchIndex': searchIndex,
    };
  }

  DeveloperTask copyWith({
    String? id,
    String? title,
    String? description,
    String? status,
    String? priority,
    List<String>? tags,
    List<String>? assignees,
    List<String>? watchers,
    String? createdBy,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? dueDate,
    String? githubUrl,
    String? designUrl,
    String? relatedTicket,
    int? activityCount,
    int? commentCount,
    List<String>? searchIndex,
  }) {
    return DeveloperTask(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      tags: tags ?? this.tags,
      assignees: assignees ?? this.assignees,
      watchers: watchers ?? this.watchers,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: dueDate ?? this.dueDate,
      githubUrl: githubUrl ?? this.githubUrl,
      designUrl: designUrl ?? this.designUrl,
      relatedTicket: relatedTicket ?? this.relatedTicket,
      activityCount: activityCount ?? this.activityCount,
      commentCount: commentCount ?? this.commentCount,
      searchIndex: searchIndex ?? this.searchIndex,
    );
  }

  static DateTime? _parseTimestamp(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }
}

class DeveloperComment {
  final String id;
  final String taskId;
  final String userId;
  final String text;
  final DateTime createdAt;

  DeveloperComment({
    required this.id,
    required this.taskId,
    required this.userId,
    required this.text,
    required this.createdAt,
  });

  factory DeveloperComment.fromMap(String id, Map<String, dynamic> data) {
    return DeveloperComment(
      id: id,
      taskId: data['taskId'] ?? '',
      userId: data['userId'] ?? '',
      text: data['text'] ?? '',
      createdAt: DeveloperTask._parseTimestamp(data['createdAt']) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'taskId': taskId,
      'userId': userId,
      'text': text,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
