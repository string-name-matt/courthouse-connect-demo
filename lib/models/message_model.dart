// lib/models/message_model.dart

import 'package:cloud_firestore/cloud_firestore.dart';

enum MessageRole { user, assistant }

class Message {
  final String id;
  final String senderId;
  final String content;
  final DateTime timestamp;
  final MessageRole role;
  final bool isRead;
  final String? pairId;

  // --- ADD THESE NEW OPTIONAL FIELDS ---
  final String? articleId;
  final String? articleTitle;
  final String? articleThumbnail;

  // --- END NEW FIELDS ---

  Message({
    required this.id,
    required this.senderId,
    required this.content,
    required this.timestamp,
    required this.role,
    required this.isRead,
    this.pairId, // Kept this as nullable to match your original
    // Add the new optional fields to the constructor
    this.articleId,
    this.articleTitle,
    this.articleThumbnail,
  });

  factory Message.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Message(
      id: doc.id,
      senderId: data['senderId'],
      content: data['content'],
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      role: data['role'] == 'user' ? MessageRole.user : MessageRole.assistant,
      isRead: data['isRead'] ?? false,
      pairId: data['pairId'],
      // Read the new nullable fields from Firestore
      articleId: data['articleId'],
      articleTitle: data['articleTitle'],
      articleThumbnail: data['articleThumbnail'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'senderId': senderId,
      'content': content,
      'timestamp': Timestamp.fromDate(timestamp),
      'role': role.name,
      'isRead': isRead,
      'pairId': pairId,
      // Add the new fields so they are saved to Firestore
      'articleId': articleId,
      'articleTitle': articleTitle,
      'articleThumbnail': articleThumbnail,
    };
  }

  // Your original toMap method, updated for consistency
  Map<String, dynamic> toMap() {
    return {
      'senderId': senderId,
      'content': content,
      'timestamp': timestamp,
      'role': role.name,
      'isRead': isRead,
      'pairId': pairId,
      // Add the new fields here as well
      'articleId': articleId,
      'articleTitle': articleTitle,
      'articleThumbnail': articleThumbnail,
    };
  }
}
