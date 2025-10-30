import 'package:cloud_firestore/cloud_firestore.dart';

class Comment {
  final String id;
  final String articleId;
  final String authorId;
  final String authorName;
  final String? authorProfileImageUrl;
  final String content;
  final DateTime timestamp;
  final List<String> likes;
  final String? parentId; // For replies
  final int replyCount;
  final bool isEdited;
  final bool isDeleted;
  final bool deletedByAdmin; // New field
  final List<Map<String, dynamic>> editHistory;

  Comment({
    required this.id,
    required this.articleId,
    required this.authorId,
    required this.authorName,
    this.authorProfileImageUrl,
    required this.content,
    required this.timestamp,
    this.likes = const [],
    this.parentId,
    this.replyCount = 0,
    this.isEdited = false,
    this.isDeleted = false,
    this.deletedByAdmin = false, // New field
    this.editHistory = const [],
  });

  factory Comment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Comment(
      id: doc.id,
      articleId: data['articleId'] ?? '',
      authorId: data['authorId'] ?? '',
      authorName: data['authorName'] ?? 'Unknown User',
      authorProfileImageUrl: data['authorProfileImageUrl'],
      content: data['content'] ?? '',
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      likes: List<String>.from(data['likes'] ?? []),
      parentId: data['parentId'],
      replyCount: data['replyCount'] ?? 0,
      isEdited: data['isEdited'] ?? false,
      isDeleted: data['isDeleted'] ?? false,
      deletedByAdmin: data['deletedByAdmin'] ?? false,
      editHistory: List<Map<String, dynamic>>.from(data['editHistory'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'articleId': articleId,
      'authorId': authorId,
      'authorName': authorName,
      'authorProfileImageUrl': authorProfileImageUrl,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      'likes': likes,
      'parentId': parentId,
      'replyCount': replyCount,
      'isEdited': isEdited,
      'isDeleted': isDeleted,
      'deletedByAdmin': deletedByAdmin,
      'editHistory': editHistory,
    };
  }
}
