import 'package:ch_connect/notification_system/providers/notifications_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

import '../../features/authentication/providers/user_provider.dart';
import '../../services/authorized_users_repo.dart';
import '../features/maintenance_board/dialogs/courtney_more_info_dialog.dart';
import '../features/maintenance_board/dialogs/maintenance_queue_dialog.dart';
import '../features/news/dialogs/article_detail_dialog.dart';
import '../features/news/models/article_model.dart';
import '../shared/widgets/courtney_notification_dialog.dart';
import '../shared/widgets/pulsing_dot.dart';
import 'models/notification_model.dart';

final userNotificationSettingsProvider =
    FutureProvider<NotificationPreferences>((ref) async {
  final user = ref.watch(userDataProvider).asData?.value;
  if (user == null) {
    return NotificationPreferences(
      articleNotifications: true,
      maintenanceNotifications: true,
      pushEnabled: true,
      emailEnabled: false,
    );
  }

  // Use UID for current user's notification settings
  final doc = await FirebaseFirestore.instance
      .collection('businesses')
      .doc('courthouse_club_fitness')
      .collection('authorized_users')
      .doc(user.id) // user.id is the UID after migration
      .collection('settings')
      .doc('notification_settings')
      .get();

  if (doc.exists) {
    return NotificationPreferences.fromMap(doc.data()!);
  } else {
    return NotificationPreferences(
      articleNotifications: true,
      maintenanceNotifications: true,
      pushEnabled: true,
      emailEnabled: false,
    );
  }
});

class NotificationPreferences {
  final bool articleNotifications;
  final bool maintenanceNotifications;
  final bool pushEnabled;
  final bool emailEnabled;

  NotificationPreferences({
    required this.articleNotifications,
    required this.maintenanceNotifications,
    required this.pushEnabled,
    required this.emailEnabled,
  });

  factory NotificationPreferences.fromMap(Map<String, dynamic> data) {
    return NotificationPreferences(
      articleNotifications: data['articleNotifications'] ?? true,
      maintenanceNotifications: data['maintenanceNotifications'] ?? true,
      pushEnabled: data['pushEnabled'] ?? true,
      emailEnabled: data['emailEnabled'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
        'articleNotifications': articleNotifications,
        'maintenanceNotifications': maintenanceNotifications,
        'pushEnabled': pushEnabled,
        'emailEnabled': emailEnabled,
      };
}

class NotificationsDrawer extends ConsumerWidget {
  const NotificationsDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userDataProvider);
    final notificationsAsync = ref.watch(notificationsProvider);

    return Drawer(
      width: 350,
      child: SafeArea(
        child: userAsync.when(
          data: (user) {
            if (user == null) {
              return const Center(child: Text('User not logged in'));
            }
            final userEmail = user.email;

            return notificationsAsync.when(
              data: (notifications) {
                final filtered = notifications
                    .where((n) => !n.dismissedBy.contains(userEmail))
                    .toList();

                final readNotifications = filtered
                    .where((n) => n.readBy.contains(userEmail))
                    .toList();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 0, 8),
                          child: Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 12.0),
                          child: _HoverLottieSettingsIcon(onTap: () {
                            // TODO: show notification settings dialog
                            showDialog(
                              context: context,
                              builder: (_) =>
                                  const NotificationSettingsDialog(),
                            );
                          }),
                        ),
                      ],
                    ),
                    const Divider(
                        height: 1, thickness: 1, color: Colors.blueGrey),
                    if (filtered.any((n) => !n.readBy.contains(userEmail)))
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.only(
                              right: 12.0, top: 8, bottom: 4),
                          child: TextButton.icon(
                            icon: const Icon(Icons.done_all, size: 16),
                            label: const Text("Mark all as read"),
                            onPressed: () async {
                              for (var n in filtered) {
                                if (!n.readBy.contains(userEmail)) {
                                  await FirebaseFirestore.instance
                                      .collection('businesses')
                                      .doc('courthouse_club_fitness')
                                      .collection('notifications')
                                      .doc(n.id)
                                      .update({
                                    'readBy': FieldValue.arrayUnion([userEmail])
                                  });
                                }
                              }
                            },
                          ),
                        ),
                      ),
                    if (readNotifications.isNotEmpty)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding:
                              const EdgeInsets.only(right: 12.0, bottom: 8),
                          child: TextButton.icon(
                            icon: const Icon(Icons.clear_all, size: 16),
                            label: const Text("Clear read"),
                            onPressed: () async {
                              for (var n in readNotifications) {
                                await FirebaseFirestore.instance
                                    .collection('businesses')
                                    .doc('courthouse_club_fitness')
                                    .collection('notifications')
                                    .doc(n.id)
                                    .update({
                                  'dismissedBy':
                                      FieldValue.arrayUnion([userEmail])
                                });
                              }
                            },
                          ),
                        ),
                      ),
                    if (filtered.isEmpty)
                      Expanded(
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedOpacity(
                                opacity: 1.0,
                                duration: const Duration(milliseconds: 800),
                                curve: Curves.easeIn,
                                child: SizedBox(
                                  height: 200,
                                  child: Lottie.asset(
                                    'assets/lottie/sleep_notification.json',
                                    repeat: true,
                                    animate: true,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                "You're all caught up!",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.blueGrey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (filtered.isNotEmpty)
                      Expanded(
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => Divider(
                            color: Colors.blueGrey.withOpacity(0.2),
                            thickness: 1,
                            height: 20,
                          ),
                          itemBuilder: (context, index) {
                            final notification = filtered[index];
                            final isRead =
                                notification.readBy.contains(userEmail);

                            return Dismissible(
                              key: Key(notification.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                color: Colors.redAccent,
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: const Icon(Icons.delete,
                                    color: Colors.white),
                              ),
                              onDismissed: (_) async {
                                await FirebaseFirestore.instance
                                    .collection('businesses')
                                    .doc('courthouse_club_fitness')
                                    .collection('notifications')
                                    .doc(notification.id)
                                    .update({
                                  'dismissedBy':
                                      FieldValue.arrayUnion([userEmail])
                                });
                              },
                              child: Material(
                                color: isRead
                                    ? Colors.white
                                    : Colors.blueGrey.shade50,
                                borderRadius: BorderRadius.circular(8),
                                child: ListTile(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  tileColor:
                                      isRead ? null : Colors.blueGrey.shade50,
                                  leading: Stack(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor:
                                            Colors.blueGrey.shade100,
                                        child: isRead
                                            ? Icon(
                                                _iconForType(notification.type),
                                                color: Colors.blueGrey.shade700,
                                              )
                                            : Lottie.asset(
                                                'assets/lottie/notification.json',
                                                repeat: true,
                                                animate: true,
                                                width: 40,
                                                height: 40,
                                                fit: BoxFit.cover,
                                              ),
                                      ),
                                      if (!isRead)
                                        const Positioned(
                                          right: 0,
                                          top: 0,
                                          child: PulsingDot(),
                                        ),
                                    ],
                                  ),
                                  title: Text(
                                    notification.message,
                                    style: TextStyle(
                                      fontWeight: isRead
                                          ? FontWeight.normal
                                          : FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: notification.timestamp != null
                                      ? Tooltip(
                                          message: DateFormat.yMMMd()
                                              .format(notification.timestamp!),
                                          child: Text(
                                            timeAgo(notification.timestamp!),
                                            style:
                                                const TextStyle(fontSize: 12),
                                          ),
                                        )
                                      : null,
                                  onTap: () async {
                                    await FirebaseFirestore.instance
                                        .collection('businesses')
                                        .doc('courthouse_club_fitness')
                                        .collection('notifications')
                                        .doc(notification.id)
                                        .update({
                                      'readBy':
                                          FieldValue.arrayUnion([userEmail])
                                    });

                                    final type = notification.type;
                                    final customType =
                                        notification.data?['type'];

                                    if (type ==
                                        NotificationType.maintenanceMoreInfo) {
                                      Navigator.of(context).pop();

                                      final requestId =
                                          notification.data?['requestId'];
                                      if (requestId == null) {
                                        _showSnackBar(
                                            context, "Missing request ID.");
                                        return;
                                      }

                                      final club = notification.data?['club'] ??
                                          'Unknown Club';
                                      final room = notification.data?['room'] ??
                                          'Unknown Room';

                                      final additionalNote =
                                          await showDialog<String>(
                                        context: context,
                                        builder: (_) => CourtneyMoreInfoDialog(
                                          requestId: requestId,
                                          club: club,
                                          room: room,
                                          onSubmit: (note) async {
                                            final user = ref
                                                .read(userDataProvider)
                                                .asData
                                                ?.value;
                                            final authorName = user != null
                                                ? '${user.firstName} ${user.lastName}'
                                                : 'Club Director';

                                            final docRef = FirebaseFirestore
                                                .instance
                                                .collection('businesses')
                                                .doc('courthouse_club_fitness')
                                                .collection('boards')
                                                .doc('maintenance')
                                                .collection('requests')
                                                .doc(requestId);

                                            await docRef.update({
                                              'additionalNotes':
                                                  FieldValue.arrayUnion([
                                                {
                                                  'note': note,
                                                  'author': authorName,
                                                  'timestamp': FieldValue
                                                      .serverTimestamp(),
                                                }
                                              ]),
                                              'status': 'in_progress',
                                            });
                                          },
                                        ),
                                      );

                                      if (additionalNote != null &&
                                          additionalNote.trim().isNotEmpty) {
                                        _showSnackBar(context,
                                            "Additional information submitted!");
                                      }

                                      return;
                                    }

                                    if (type == NotificationType.general &&
                                        customType == 'article') {
                                      final articleId =
                                          notification.data?['articleId'];
                                      if (articleId == null ||
                                          articleId.isEmpty) {
                                        _showSnackBar(
                                            context, "Missing article ID.");
                                        return;
                                      }

                                      Navigator.of(context).pop();

                                      final doc = await FirebaseFirestore
                                          .instance
                                          .collection('businesses')
                                          .doc('courthouse_club_fitness')
                                          .collection('articles')
                                          .doc(articleId)
                                          .get();

                                      if (!doc.exists) {
                                        _showSnackBar(context,
                                            "Article deleted or expired.");
                                        return;
                                      }

                                      final article =
                                          Article.fromFirestore(doc);
                                      final user = ref
                                          .read(userDataProvider)
                                          .asData
                                          ?.value;

                                      final isTargeted =
                                          article.targetJobTitles.isEmpty &&
                                                  !article.targetInstructors ||
                                              user == null ||
                                              user.isAdmin ||
                                              article.targetInstructors &&
                                                  user.isInstructor ||
                                              article.targetJobTitles
                                                  .contains(user.jobTitle);

                                      if (!isTargeted) {
                                        _showSnackBar(context,
                                            "You don’t have access to this article.");
                                        return;
                                      }

                                      showDialog(
                                        context: context,
                                        builder: (_) => ArticleDetailDialog(
                                            article: article),
                                      );
                                    }

                                    if (type ==
                                        NotificationType.maintenanceCompleted) {
                                      Navigator.of(context).pop();

                                      final user = ref
                                          .read(userDataProvider)
                                          .asData
                                          ?.value;
                                      showDialog(
                                        context: context,
                                        builder: (_) =>
                                            CourtneyNotificationDialog(
                                          message:
                                              "Hey ${user?.firstName ?? 'there'}! The maintenance request you submitted for ${notification.data?['room'] ?? 'a room'} at ${notification.data?['club'] ?? 'your club'} has been completed. Thanks for helping keep Courthouse even better!",
                                        ),
                                      );
                                    }

                                    if (type ==
                                        NotificationType
                                            .maintenanceNewRequest) {
                                      Navigator.of(context).pop();
                                      showDialog(
                                        context: context,
                                        builder: (_) =>
                                            const MaintenanceQueueDialog(),
                                      );
                                    }
                                  },
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) =>
                  const Center(child: Text('Error loading notifications')),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => const Center(child: Text('Error loading user')),
        ),
      ),
    );
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.maintenanceCompleted:
        return Icons.check_circle;
      case NotificationType.maintenanceMoreInfo:
        return Icons.info_outline;
      case NotificationType.maintenanceNewRequest:
        return Icons.build;
      case NotificationType.reminder:
        return Icons.alarm;
      case NotificationType.general:
      default:
        return Icons.notifications;
    }
  }

  String timeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inSeconds < 60) return "${diff.inSeconds}s ago";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${diff.inDays}d ago";
  }

  void _showSnackBar(BuildContext context, String message) {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    });
  }
}

class _HoverLottieSettingsIcon extends StatefulWidget {
  final VoidCallback onTap;

  const _HoverLottieSettingsIcon({required this.onTap});

  @override
  State<_HoverLottieSettingsIcon> createState() =>
      _HoverLottieSettingsIconState();
}

class _HoverLottieSettingsIconState extends State<_HoverLottieSettingsIcon> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click, // ✅ This adds the pointer cursor
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Lottie.asset(
            'assets/lottie/settings_icon.json',
            animate: _isHovered,
            repeat: true,
          ),
        ),
      ),
    );
  }
}

class NotificationSettingsDialog extends ConsumerStatefulWidget {
  const NotificationSettingsDialog({super.key});

  @override
  ConsumerState<NotificationSettingsDialog> createState() =>
      _NotificationSettingsDialogState();
}

class _NotificationSettingsDialogState
    extends ConsumerState<NotificationSettingsDialog> {
  bool articleNotifications = true;
  bool maintenanceNotifications = true;
  bool pushEnabled = true;
  bool emailEnabled = false;

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(userNotificationSettingsProvider).maybeWhen(
          data: (settings) => settings,
          orElse: () => NotificationPreferences(
            articleNotifications: true,
            maintenanceNotifications: true,
            pushEnabled: true,
            emailEnabled: false,
          ),
        );
    articleNotifications = prefs.articleNotifications;
    maintenanceNotifications = prefs.maintenanceNotifications;
    pushEnabled = prefs.pushEnabled;
    emailEnabled = prefs.emailEnabled;
    setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Notification Settings"),
      content: isLoading
          ? const CircularProgressIndicator()
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile.adaptive(
                  title: const Text("Article Notifications"),
                  value: articleNotifications,
                  onChanged: (v) => setState(() => articleNotifications = v),
                ),
                SwitchListTile.adaptive(
                  title: const Text("Maintenance Updates"),
                  value: maintenanceNotifications,
                  onChanged: (v) =>
                      setState(() => maintenanceNotifications = v),
                ),
                SwitchListTile.adaptive(
                  title: const Text("Enable Push Notifications"),
                  value: pushEnabled,
                  onChanged: (v) => setState(() => pushEnabled = v),
                ),
                SwitchListTile.adaptive(
                  title: const Text("Send to Email"),
                  value: emailEnabled,
                  onChanged: (v) => setState(() => emailEnabled = v),
                ),
              ],
            ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("Cancel"),
        ),
        ElevatedButton(
          onPressed: () async {
            final user = ref.read(userDataProvider).asData?.value;
            if (user == null) return;

            final data = NotificationPreferences(
              articleNotifications: articleNotifications,
              maintenanceNotifications: maintenanceNotifications,
              pushEnabled: pushEnabled,
              emailEnabled: emailEnabled,
            );

            // Primary write to UID doc
            final base = FirebaseFirestore.instance
                .collection('businesses')
                .doc('courthouse_club_fitness')
                .collection('authorized_users');
                
            final uidRef = base.doc(user.id); // user.id is the UID
            await uidRef
                .collection('settings')
                .doc('notification_settings')
                .set(data.toMap());
            
            // TODO(uid-migration): remove legacy email mirror once dualWriteDuringMigration=false
            if (AuthorizedUsersRepo.dualWriteDuringMigration) {
              final legacyRef = base.doc(user.email);
              await legacyRef
                  .collection('settings')
                  .doc('notification_settings')
                  .set(data.toMap());
            }

            Navigator.of(context).pop();
          },
          child: const Text("Save", style: TextStyle(color: Colors.white)),
        )
      ],
    );
  }
}
