import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../providers/user_by_id_provider.dart';
import '../models/marketing_project_model.dart';

class ProjectCommentTile extends ConsumerWidget {
  final ProjectComment comment;
  final MarketingProject project;
  final String currentUserId;
  final bool isAdmin;
  final bool isReplying;
  final Function() onReplyTap;
  final Function() onCancelReply;
  final Function(String text) onSubmitReply;
  final Function() onEditComment;
  final Function() onDeleteComment;
  final Function() onToggleLike;
  final TextEditingController replyController;
  final void Function(CommentReply reply) onDeleteReply;
  final void Function(CommentReply reply) onEditReply;
  final void Function(CommentReply reply)? onReplyToReply;
  final void Function(CommentReply reply)? onToggleReplyLike;

  const ProjectCommentTile({
    super.key,
    required this.comment,
    required this.project,
    required this.currentUserId,
    required this.isAdmin,
    required this.isReplying,
    required this.replyController,
    required this.onReplyTap,
    required this.onCancelReply,
    required this.onSubmitReply,
    required this.onEditComment,
    required this.onDeleteComment,
    required this.onToggleLike,
    required this.onDeleteReply,
    required this.onEditReply,
    required this.onReplyToReply,
    required this.onToggleReplyLike,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwner = comment.userId == currentUserId;
    final canModify = isOwner || isAdmin;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main comment avatar
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: _buildUserAvatar(ref, comment.userId, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Text(
                      comment.userName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('MMM d, yyyy • h:mm a')
                          .format(comment.timestamp.toDate().toLocal()),
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    const Spacer(),
                    if (canModify)
                      PopupMenuButton<String>(
                        onSelected: (value) {
                          if (value == 'edit') onEditComment();
                          if (value == 'delete') onDeleteComment();
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text("Edit")),
                          PopupMenuItem(value: 'delete', child: Text("Delete")),
                        ],
                        icon: const Icon(Icons.more_vert, size: 18),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(comment.text),

                // Like and reply buttons (main comment)
                const SizedBox(height: 8),
                Row(
                  children: [
                    Consumer(
                      builder: (context, ref, _) {
                        final userProviders = comment.likes
                            .map((uid) => ref.watch(userByIdProvider(uid)))
                            .toList();

                        final isLoading =
                            userProviders.any((async) => async.isLoading);

                        final names = userProviders
                            .map((async) =>
                                async.whenOrNull(
                                    data: (user) => user?.fullName) ??
                                '')
                            .where((name) => name.isNotEmpty)
                            .toList();

                        final tooltipMessage = isLoading
                            ? 'Loading likes...'
                            : names.isNotEmpty
                                ? names.join(',\n')
                                : '${comment.likes.length} like${comment.likes.length == 1 ? '' : 's'}';

                        return Tooltip(
                            message: tooltipMessage,
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: onToggleLike,
                                child: Row(
                                  children: [
                                    Icon(
                                      comment.likes.contains(currentUserId)
                                          ? Icons.thumb_up_alt
                                          : Icons.thumb_up_alt_outlined,
                                      size: 16,
                                      color: Colors.blue,
                                    ),
                                    const SizedBox(width: 4),
                                    Text('${comment.likes.length}',
                                        style: const TextStyle(fontSize: 12)),
                                  ],
                                ),
                              ),
                            ));
                      },
                    ),
                    const SizedBox(width: 16),
                    TextButton(
                        onPressed: onReplyTap, child: const Text("Reply")),
                  ],
                ),

                // Replies
                const SizedBox(height: 8),
                ...comment.replies.map((reply) {
                  final isReplyOwner = reply.userId == currentUserId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2, left: 12),
                          child: _buildUserAvatar(ref, reply.userId, size: 12),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    reply.userName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    DateFormat('MMM d, yyyy • h:mm a').format(
                                        reply.timestamp.toDate().toLocal()),
                                    style: const TextStyle(
                                        fontSize: 10, color: Colors.grey),
                                  ),
                                  const Spacer(),
                                  if (isReplyOwner || isAdmin)
                                    PopupMenuButton<String>(
                                      onSelected: (value) {
                                        if (value == 'edit') onEditReply(reply);
                                        if (value == 'delete')
                                          onDeleteReply(reply);
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                            value: 'edit', child: Text("Edit")),
                                        PopupMenuItem(
                                            value: 'delete',
                                            child: Text("Delete")),
                                      ],
                                      icon:
                                          const Icon(Icons.more_vert, size: 16),
                                      tooltip: 'More actions',
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(reply.text),
                              Row(
                                children: [
                                  Consumer(
                                    builder: (context, ref, _) {
                                      final userFutures = reply.likes
                                          .map((uid) =>
                                              ref.watch(userByIdProvider(uid)))
                                          .toList();

                                      final names = userFutures
                                          .map((async) =>
                                              async.whenOrNull(
                                                  data: (u) => u?.fullName) ??
                                              '')
                                          .where((name) => name.isNotEmpty)
                                          .toList();

                                      return Tooltip(
                                          message: names.isNotEmpty
                                              ? names.join(',\n')
                                              : '${reply.likes.length} like${reply.likes.length == 1 ? '' : 's'}',
                                          child: MouseRegion(
                                            cursor: SystemMouseCursors.click,
                                            child: GestureDetector(
                                              onTap: () => onToggleReplyLike
                                                  ?.call(reply),
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    reply.likes.contains(
                                                            currentUserId)
                                                        ? Icons.thumb_up_alt
                                                        : Icons
                                                            .thumb_up_alt_outlined,
                                                    size: 14,
                                                    color: Colors.blue,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text('${reply.likes.length}',
                                                      style: const TextStyle(
                                                          fontSize: 11)),
                                                ],
                                              ),
                                            ),
                                          ));
                                    },
                                  ),
                                  const SizedBox(width: 12),
                                  TextButton(
                                    onPressed: () =>
                                        onReplyToReply?.call(reply),
                                    style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero),
                                    child: const Text("Reply"),
                                  ),
                                ],
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),

                // Inline reply input
                if (isReplying) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: replyController,
                          autofocus: true,
                          onSubmitted: (_) =>
                              onSubmitReply(replyController.text),
                          decoration: const InputDecoration(
                            hintText: "Reply...",
                            isDense: true,
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(
                                horizontal: 8, vertical: 6),
                          ),
                        ),
                      ),
                      IconButton(
                          icon: const Icon(Icons.send),
                          onPressed: () => onSubmitReply(replyController.text)),
                      IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: onCancelReply),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserAvatar(WidgetRef ref, String userId, {double size = 16}) {
    final userAsync = ref.watch(userByIdProvider(userId));

    return userAsync.when(
      data: (user) {
        if (user == null) {
          return CircleAvatar(
            radius: size,
            backgroundColor: Colors.grey[300],
            child: Icon(Icons.person, size: size - 2),
          );
        }

        final profileUrl = user.profilePicture;
        final initials = '${user.firstName[0]}${user.lastName[0]}';

        if (!profileUrl.startsWith('http')) {
          // This is the fallback asset path from the getter
          return CircleAvatar(
            radius: size,
            backgroundImage: AssetImage(profileUrl),
          );
        }

        return SizedBox(
          width: size * 2,
          height: size * 2,
          child: ClipOval(
            child: CachedNetworkImage(
              imageUrl: profileUrl,
              fit: BoxFit.cover,
              placeholder: (_, __) => CircleAvatar(
                radius: size,
                backgroundColor: Colors.grey[200],
                child: Text(initials, style: TextStyle(fontSize: size - 4)),
              ),
              errorWidget: (_, __, ___) => CircleAvatar(
                radius: size,
                backgroundImage:
                    const AssetImage('assets/images/default_profile.png'),
              ),
            ),
          ),
        );
      },
      loading: () => CircleAvatar(
        radius: size,
        child: const CircularProgressIndicator(strokeWidth: 2),
      ),
      error: (_, __) => CircleAvatar(
        radius: size,
        child: Icon(Icons.person, size: size - 2),
      ),
    );
  }
}
