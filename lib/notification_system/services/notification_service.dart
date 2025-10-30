// lib/notification_system/services/notification_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/fcm_utils.dart';
import '../models/notification_model.dart';
import '../../services/email_alias_lookup.dart';

class NotificationService {
  static final _collection = FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('notifications');

  /// Create a notification with one or many recipients
  static Future<void> createSharedNotification({
    required List<String> recipientIds,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    if (recipientIds.isEmpty) return;

    await _collection.add({
      'recipientIds': recipientIds,
      'message': message,
      'type': type.toString().split('.').last,
      'timestamp': FieldValue.serverTimestamp(),
      'readBy': [], // Track which users have read the notification
      'data': data,
    });
  }

  /// Shortcut: Send to a single user
  static Future<void> send({
    required String recipientId,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    await createSharedNotification(
      recipientIds: [recipientId],
      message: message,
      type: type,
      data: data,
    );
  }

  /// Shortcut: Send to multiple users
  static Future<void> sendToMultiple({
    required List<String> recipientIds,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    await createSharedNotification(
      recipientIds: recipientIds,
      message: message,
      type: type,
      data: data,
    );
  }

  /// Shortcut: Send to all authorized users
  static Future<void> sendToAll({
    required String message,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .get();

    final ids = snapshot.docs.map((doc) => doc.id).toList();

    await sendToMultiple(
      recipientIds: ids,
      message: message,
      type: type,
      data: data,
    );
  }

  /// Shortcut: Send to all instructors
  static Future<void> sendToInstructors({
    required String message,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .where('isInstructor', isEqualTo: true)
        .get();

    final ids = snapshot.docs.map((doc) => doc.id).toList();

    await sendToMultiple(
      recipientIds: ids,
      message: message,
      type: type,
      data: data,
    );
  }

  /// Shortcut: Send to instructors of specific class
  static Future<void> sendToClassInstructors({
    required List<String> instructorEmails,
    required String message,
    required NotificationType type,
    Map<String, dynamic>? data,
  }) async {
    final lookup = EmailAliasLookup();
    final resolvedIds = <String>[];
    
    // Resolve emails to UIDs
    for (final email in instructorEmails) {
      final uid = await lookup.uidForEmail(email.toLowerCase());
      if (uid != null) {
        resolvedIds.add(uid);
      } else if (email.contains('@')) {
        // TODO: remove legacy fallback once dualWriteDuringMigration=false
        resolvedIds.add(email.toLowerCase());
      } else {
        // Assume it's already a UID
        resolvedIds.add(email);
      }
    }

    await sendToMultiple(
      recipientIds: resolvedIds,
      message: message,
      type: type,
      data: data,
    );
  }

  /// Sends test notification to a single user
  static Future<void> sendTest({
    required String testerId,
    required String message,
  }) async {
    await send(
      recipientId: testerId,
      message: message,
      type: NotificationType.general,
      data: {'test': true},
    );
  }

  /// Sends article update to matching group
  static Future<void> sendArticleNotification({
    required String articleId,
    required String title,
    required bool targetInstructors,
    required List<String> targetJobTitles,
    bool sendToAll = false,
    bool sendPush = false,
  }) async {
    final usersRef = FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users');

    QuerySnapshot<Map<String, dynamic>> snapshot;

    if (sendToAll) {
      snapshot = await usersRef.get();
    } else if (targetInstructors) {
      snapshot = await usersRef.where('isInstructor', isEqualTo: true).get();
    } else if (targetJobTitles.isNotEmpty) {
      snapshot =
          await usersRef.where('jobTitle', whereIn: targetJobTitles).get();
    } else {
      snapshot = await usersRef.get();
    }

    final ids = snapshot.docs.map((doc) => doc.id).toList();

    await sendToMultiple(
      recipientIds: ids,
      message: "New Article: $title",
      type: NotificationType.general,
      data: {
        'type': 'article',
        'articleId': articleId, // <- this needs to be passed into this function
      },
    );

    if (sendPush) {
      for (final doc in snapshot.docs) {
        final token = doc.data()['fcmToken'];
        if (token != null && token is String && token.isNotEmpty) {
          await FCMUtils.sendPushNotification(
            token: token,
            title: "New Article",
            body: title,
            data: {
              'type': 'article',
              'articleTitle': title,
            },
          );
        }
      }
    }
  }
}
