import 'package:cloud_firestore/cloud_firestore.dart';

class MarketingProject {
  final String id;
  final String title;
  final Timestamp? deadline;
  final String status;
  final List<String> assignedTo;
  final List<String> designLinks;
  final bool requiresCopy;
  final bool requiresDesign;
  final bool requiresPhoto;
  final List<ChecklistItem> checklist;
  final List<ProjectComment> comments;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;
  final List<String> sections;
  final String? copyContent;
  final Map<String, String>? driveFolders;

  MarketingProject({
    required this.id,
    required this.title,
    this.deadline,
    required this.status,
    required this.assignedTo,
    required this.designLinks,
    required this.requiresCopy,
    required this.requiresDesign,
    required this.requiresPhoto,
    required this.checklist,
    required this.comments,
    this.createdAt,
    this.updatedAt,
    required this.sections,
    this.copyContent,
    this.driveFolders,
  });

  factory MarketingProject.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MarketingProject(
      id: doc.id,
      title: data['title'] ?? '',
      deadline: data['deadline'],
      status: data['status'] ?? 'upcoming',
      assignedTo: List<String>.from(data['assignedTo'] ?? []),
      designLinks: List<String>.from(data['designLinks'] ?? []),
      requiresCopy: data['requiresCopy'] ?? false,
      requiresDesign: data['requiresDesign'] ?? false,
      requiresPhoto: data['requiresPhoto'] ?? false,
      checklist: (data['checklist'] as List<dynamic>? ?? [])
          .map((e) => ChecklistItem.fromMap(e))
          .toList(),
      comments: (data['comments'] as List<dynamic>? ?? [])
          .map((e) => ProjectComment.fromMap(e))
          .toList(),
      createdAt: data['createdAt'],
      updatedAt: data['updatedAt'],
      sections: List<String>.from(data['sections'] ?? []),
      copyContent: data['copyContent'],
      driveFolders: data['driveFolders'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'deadline': deadline,
      'status': status,
      'assignedTo': assignedTo,
      'designLinks': designLinks,
      'requiresCopy': requiresCopy,
      'requiresDesign': requiresDesign,
      'requiresPhoto': requiresPhoto,
      'checklist': checklist.map((e) => e.toMap()).toList(),
      'comments': comments.map((e) => e.toMap()).toList(),
      'createdAt': createdAt,
      'updatedAt': updatedAt,
      'sections': sections,
      'copyContent': copyContent,
      'driveFolders': driveFolders,
    };
  }
}

class ChecklistItem {
  final String label;
  final bool done;

  ChecklistItem({required this.label, required this.done});

  factory ChecklistItem.fromMap(Map<String, dynamic> map) {
    return ChecklistItem(
      label: map['label'] ?? '',
      done: map['done'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'label': label,
        'done': done,
      };
}

class ProjectComment {
  final String text;
  final String userId;
  final String userName;
  final String section;
  final Timestamp timestamp;
  final List<CommentReply> replies;
  final List<String> likes;

  ProjectComment({
    required this.text,
    required this.userId,
    required this.userName,
    required this.section,
    required this.timestamp,
    required this.replies,
    required this.likes,
  });

  ProjectComment copyWith({
    String? text,
    String? userId,
    String? userName,
    String? section,
    Timestamp? timestamp,
    List<CommentReply>? replies,
    List<String>? likes,
  }) {
    return ProjectComment(
      text: text ?? this.text,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      section: section ?? this.section,
      timestamp: timestamp ?? this.timestamp,
      replies: replies ?? this.replies,
      likes: likes ?? this.likes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'userId': userId,
      'userName': userName,
      'section': section,
      'timestamp': timestamp,
      'replies': replies.map((r) => r.toMap()).toList(),
      'likes': likes,
    };
  }

  factory ProjectComment.fromMap(Map<String, dynamic> map) {
    return ProjectComment(
      text: map['text'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      section: map['section'] ?? '',
      timestamp: map['timestamp'] ?? Timestamp.now(),
      replies: (map['replies'] as List<dynamic>? ?? [])
          .map((e) => CommentReply.fromMap(e))
          .toList(),
      likes: List<String>.from(map['likes'] ?? []),
    );
  }
}

class CommentReply {
  final String text;
  final String userId;
  final String userName;
  final Timestamp timestamp;
  final List<String> likes;

  CommentReply({
    required this.text,
    required this.userId,
    required this.userName,
    required this.timestamp,
    required this.likes,
  });

  CommentReply copyWith({
    String? text,
    String? userId,
    String? userName,
    Timestamp? timestamp,
    List<String>? likes,
  }) {
    return CommentReply(
      text: text ?? this.text,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      timestamp: timestamp ?? this.timestamp,
      likes: likes ?? this.likes,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'text': text,
      'userId': userId,
      'userName': userName,
      'timestamp': timestamp,
      'likes': likes,
    };
  }

  factory CommentReply.fromMap(Map<String, dynamic> map) {
    return CommentReply(
      text: map['text'] ?? '',
      userId: map['userId'] ?? '',
      userName: map['userName'] ?? '',
      timestamp: map['timestamp'] ?? Timestamp.now(),
      likes: List<String>.from(map['likes'] ?? []),
    );
  }
}
