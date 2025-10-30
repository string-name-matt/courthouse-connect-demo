// lib/notification_system/providers/notifications_provider.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/providers/user_provider.dart';
import '../models/notification_model.dart';

final notificationsProvider = StreamProvider<List<NotificationModel>>((ref) {
  final userAsync = ref.watch(userDataProvider);

  return userAsync.when(
    data: (user) {
      if (user == null) {
        return const Stream.empty();
      }

      final userEmail = user.email;

      return FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('notifications')
          .orderBy('timestamp', descending: true)
          .snapshots()
          .map((snapshot) {
        return snapshot.docs
            .map((doc) {
              final data = doc.data();
              return NotificationModel(
                id: doc.id,
                message: data['message'] ?? '',
                type: NotificationTypeExtension.fromString(data['type']),
                timestamp: (data['timestamp'] as Timestamp?)?.toDate(),
                recipientIds: List<String>.from(data['recipientIds'] ?? []),
                readBy: List<String>.from(data['readBy'] ?? []),
                dismissedBy: List<String>.from(data['dismissedBy'] ?? []),
                data: Map<String, dynamic>.from(data['data'] ?? {}),
              );
            })
            .where((n) => n.recipientIds.contains(userEmail))
            .toList();
      });
    },
    loading: () => const Stream.empty(),
    error: (_, __) => const Stream.empty(),
  );
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifications = ref.watch(notificationsProvider).asData?.value ?? [];
  final user = ref.watch(userDataProvider).asData?.value;

  if (user == null) return 0;

  return notifications.where((n) => !n.readBy.contains(user.email)).length;
});
