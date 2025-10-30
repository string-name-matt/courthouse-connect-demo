import 'package:ch_connect/features/marketing_board/widgets/project_comment_tile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/app_user_provider.dart';
import '../../../services/google_auth_service.dart';
import '../dialogs/comment_dialog_helpers.dart';
import '../models/marketing_project_model.dart';
import '../providers/marketing_board_provider.dart';
import '../services/comment_actions.dart';

class SectionCommentDrawer extends ConsumerStatefulWidget {
  final String projectId;
  final String section;

  const SectionCommentDrawer({
    super.key,
    required this.projectId,
    required this.section,
  });

  @override
  ConsumerState<SectionCommentDrawer> createState() =>
      _SectionCommentDrawerState();
}

class _SectionCommentDrawerState extends ConsumerState<SectionCommentDrawer> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _replyController = TextEditingController();
  bool _saving = false;
  ProjectComment? _replyingTo;

  Future<void> _confirmDeleteComment(
    MarketingProject project,
    ProjectComment comment,
  ) async {
    final shouldDelete = await showConfirmDeleteDialog(
      context: context,
      title: 'Delete comment?',
      message: 'This will also delete all replies. Are you sure?',
    );
    if (!shouldDelete) return;

    await CommentActions.deleteComment(
      project: project,
      comment: comment,
    );
  }

  Future<void> _editComment(
    MarketingProject project,
    ProjectComment comment,
  ) async {
    final updated = await showEditTextDialog(
      context: context,
      title: 'Edit Comment',
      initialText: comment.text,
    );
    if (updated == null || updated.isEmpty) return;

    await CommentActions.editComment(
      project: project,
      updatedComment: comment.copyWith(text: updated),
    );
  }

  Future<void> _toggleCommentLike(
    MarketingProject project,
    ProjectComment comment,
    String currentUid,
  ) async {
    await CommentActions.toggleLike(
      project: project,
      comment: comment,
      currentUid: currentUid,
    );
  }

  Future<void> _postComment(MarketingProject project) async {
    if (_controller.text.trim().isEmpty) return;
    setState(() => _saving = true);

    final appUser = ref.read(appUserProvider);
    final newComment = ProjectComment(
      text: _controller.text.trim(),
      userId: appUser.user?.id ?? '',
      userName: appUser.fullName,
      section: widget.section,
      timestamp: Timestamp.now(),
      replies: [],
      likes: [],
    );

    await CommentActions.addComment(
      project: project,
      newComment: newComment,
    );

    setState(() {
      _controller.clear();
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final projectAsync =
        ref.watch(marketingProjectStreamProvider(widget.projectId));

    return projectAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading comments: $e')),
      data: (project) {
        final sectionComments =
            project.comments.where((c) => c.section == widget.section).toList();
        final appUser = ref.read(appUserProvider);
        final currentUid = appUser.user?.id ?? '';
        final isAdmin = appUser.isAdmin;

        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            elevation: 8,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              bottomLeft: Radius.circular(16),
            ),
            child: Container(
              width: 400,
              height: MediaQuery.of(context).size.height,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(16),
                  bottomLeft: Radius.circular(16),
                ),
              ),
              child: Column(
                children: [
                  // Header
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey, width: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Comments: ${widget.section.toUpperCase()}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ),

                  // Comments list
                  Expanded(
                    child: sectionComments.isEmpty
                        ? const Center(child: Text("No comments yet."))
                        : ListView(
                            padding: const EdgeInsets.all(16),
                            children: sectionComments.map((comment) {
                              return ProjectCommentTile(
                                comment: comment,
                                project: project,
                                currentUserId: currentUid,
                                isAdmin: isAdmin,
                                isReplying: _replyingTo == comment,
                                replyController: _replyController,
                                onReplyTap: () {
                                  final currentUser = ref.read(appUserProvider);
                                  final isReplyingToSelf =
                                      comment.userId == currentUser.user?.id;

                                  setState(() {
                                    _replyingTo = comment;
                                    _replyController.text = isReplyingToSelf
                                        ? ''
                                        : '@${comment.userName} ';
                                  });
                                },
                                onCancelReply: () {
                                  setState(() {
                                    _replyingTo = null;
                                    _replyController.clear();
                                  });
                                },
                                onSubmitReply: (text) async {
                                  if (text.trim().isEmpty) return;
                                  final appUser = ref.read(appUserProvider);
                                  final newReply = CommentReply(
                                    text: text.trim(),
                                    userId: appUser.user?.id ?? '',
                                    userName: appUser.fullName,
                                    timestamp: Timestamp.now(),
                                    likes: [],
                                  );
                                  await CommentActions.addReply(
                                    project: project,
                                    comment: comment,
                                    newReply: newReply,
                                  );
                                  setState(() {
                                    _replyingTo = null;
                                    _replyController.clear();
                                  });
                                },
                                onDeleteReply: (reply) async {
                                  final confirm = await showConfirmDeleteDialog(
                                    context: context,
                                    title: 'Delete Reply',
                                    message:
                                        'Are you sure you want to delete this reply?',
                                  );
                                  if (!confirm) return;

                                  await CommentActions.deleteReply(
                                    project: project,
                                    comment: comment,
                                    reply: reply,
                                  );
                                  setState(() {
                                    _replyingTo = null;
                                    _replyController.clear();
                                  });
                                },
                                onEditReply: (reply) async {
                                  final updatedText = await showEditTextDialog(
                                    context: context,
                                    title: 'Edit Reply',
                                    initialText: reply.text,
                                  );
                                  if (updatedText == null ||
                                      updatedText.trim().isEmpty) return;

                                  final updatedReply =
                                      reply.copyWith(text: updatedText.trim());

                                  await CommentActions.editReply(
                                    project: project,
                                    comment: comment,
                                    updatedReply: updatedReply,
                                  );
                                },
                                onToggleReplyLike: (reply) =>
                                    CommentActions.toggleReplyLike(
                                  project: project,
                                  comment: comment,
                                  reply: reply,
                                  currentUid: currentUid,
                                ),
                                onReplyToReply: (reply) {
                                  final currentUser = ref.read(appUserProvider);
                                  final isReplyingToSelf =
                                      reply.userId == currentUser.user?.id;

                                  setState(() {
                                    _replyingTo = comment;
                                    _replyController.text = isReplyingToSelf
                                        ? ''
                                        : '@${reply.userName} ';
                                  });
                                },
                                onEditComment: () =>
                                    _editComment(project, comment),
                                onDeleteComment: () =>
                                    _confirmDeleteComment(project, comment),
                                onToggleLike: () => _toggleCommentLike(
                                    project, comment, currentUid),
                              );
                            }).toList(),
                          ),
                  ),

                  // New comment field
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      border: Border(
                          top: BorderSide(color: Colors.grey, width: 0.2)),
                    ),
                    child: Column(
                      children: [
                        TextField(
                          controller: _controller,
                          decoration: const InputDecoration(
                            hintText: "Add a comment...",
                            border: OutlineInputBorder(),
                          ),
                          minLines: 2,
                          maxLines: 4,
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed:
                                _saving ? null : () => _postComment(project),
                            icon: _saving
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.send, color: Colors.white),
                            label: const Text("Post",
                                style: TextStyle(color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class ConnectGoogleDriveButton extends StatefulWidget {
  const ConnectGoogleDriveButton({super.key});

  @override
  State<ConnectGoogleDriveButton> createState() =>
      _ConnectGoogleDriveButtonState();
}

class _ConnectGoogleDriveButtonState extends State<ConnectGoogleDriveButton> {
  final _service = GoogleAuthService();
  bool _connecting = false;

  Future<void> _connect() async {
    setState(() => _connecting = true);
    try {
      final token = await GoogleAuthService.requestAccessToken();
      if (token != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connected to Google Drive')),
        );
      }
    } catch (e) {
      print('Error during Google Drive auth: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to connect to Google Drive')),
      );
    } finally {
      setState(() => _connecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.cloud),
      label: Text(_connecting ? 'Connecting...' : 'Connect Google Drive'),
      onPressed: _connecting ? null : _connect,
    );
  }
}
