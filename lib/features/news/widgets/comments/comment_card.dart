import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../authentication/providers/user_provider.dart';
import '../../models/comment_model.dart';
import '../../providers/comment_provider.dart';
import 'comment_section.dart';

class CommentCard extends ConsumerStatefulWidget {
  final Comment comment;
  final Function(Comment) onReply;
  final bool isReply;

  const CommentCard({
    super.key,
    required this.comment,
    required this.onReply,
    this.isReply = false,
  });

  @override
  ConsumerState<CommentCard> createState() => _CommentCardState();
}

class _CommentCardState extends ConsumerState<CommentCard> {
  bool _showReplies = false;
  bool _isEditing = false;
  late TextEditingController _editController;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController(text: widget.comment.content);
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  void _onDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Comment?'),
        content: const Text('Are you sure you want to delete this comment?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(commentProvider).deleteComment(widget.comment);
    }
  }

  void _onSaveEdit() async {
    if (_editController.text.trim().isEmpty) return;
    await ref
        .read(commentProvider)
        .editComment(widget.comment.id, _editController.text.trim());
    if (mounted) {
      setState(() => _isEditing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userDataProvider).asData?.value;
    final isAdmin = ref.watch(isAdminProvider);
    final isAuthor = user?.id == widget.comment.authorId;
    final hasLiked = user != null && widget.comment.likes.contains(user.id);

    final isRemovedByAdmin =
        widget.comment.isDeleted && widget.comment.deletedByAdmin;

    final canEdit = isAuthor && !widget.comment.isDeleted;
    final canDelete = (isAuthor || isAdmin) && !widget.comment.isDeleted;

    return Padding(
      padding: EdgeInsets.only(left: widget.isReply ? 36.0 : 0, top: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: widget.comment.authorProfileImageUrl != null
                    ? NetworkImage(widget.comment.authorProfileImageUrl!)
                    : null,
                child: widget.comment.authorProfileImageUrl == null
                    ? const Icon(Icons.person)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          widget.comment.authorName,
                          style: GoogleFonts.roboto(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isRemovedByAdmin ? Colors.grey : null,
                          ),
                        ),
                        const Spacer(),
                        if (canEdit || canDelete)
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: PopupMenuButton<String>(
                              padding: EdgeInsets.zero,
                              icon: const Icon(Icons.more_horiz, size: 18),
                              onSelected: (value) {
                                if (value == 'edit') {
                                  setState(() => _isEditing = true);
                                } else if (value == 'delete') {
                                  _onDelete();
                                }
                              },
                              itemBuilder: (context) => [
                                if (canEdit)
                                  const PopupMenuItem(
                                      value: 'edit', child: Text('Edit')),
                                if (canDelete)
                                  const PopupMenuItem(
                                      value: 'delete', child: Text('Delete')),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (_isEditing)
                      _buildEditField()
                    else
                      SelectableText(
                        widget.comment.content,
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          color: isRemovedByAdmin ? Colors.grey : null,
                          fontStyle: isRemovedByAdmin
                              ? FontStyle.italic
                              : FontStyle.normal,
                        ),
                      ),
                    const SizedBox(height: 4),
                    if (!_isEditing) _buildActionBar(hasLiked, user),
                  ],
                ),
              ),
            ],
          ),
          if (widget.comment.replyCount > 0 &&
              !widget.isReply &&
              !widget.comment.isDeleted)
            Padding(
              padding: const EdgeInsets.only(left: 48.0, top: 4.0),
              child: TextButton(
                onPressed: () => setState(() => _showReplies = !_showReplies),
                child: Text(
                  _showReplies
                      ? 'Hide Replies'
                      : 'View ${widget.comment.replyCount} replies',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          if (_showReplies)
            RepliesSection(
              parentId: widget.comment.id,
              onReply: widget.onReply,
            ),
        ],
      ),
    );
  }

  Widget _buildEditField() {
    return Column(
      children: [
        TextField(
          controller: _editController,
          autofocus: true,
          maxLines: null,
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.all(8),
            isDense: true,
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => setState(() {
                _isEditing = false;
                _editController.text = widget.comment.content;
              }),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: _onSaveEdit,
              child: const Text('Save'),
            ),
          ],
        )
      ],
    );
  }

  Widget _buildActionBar(bool hasLiked, dynamic user) {
    final isRemovedByAdmin =
        widget.comment.isDeleted && widget.comment.deletedByAdmin;
    if (isRemovedByAdmin) {
      return Text(
        'Removed by Admin - ${_formatTime(widget.comment.timestamp)}',
        style: TextStyle(
            fontSize: 11, color: Colors.grey[600], fontStyle: FontStyle.italic),
      );
    }

    return Row(
      children: [
        Text(
          _formatTime(widget.comment.timestamp),
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
        ),
        if (widget.comment.isEdited) ...[
          const SizedBox(width: 6),
          Text(
            '(edited)',
            style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
                fontStyle: FontStyle.italic),
          ),
        ],
        const SizedBox(width: 16),
        TextButton(
          onPressed: () => widget.onReply(widget.comment),
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            minimumSize: const Size(30, 20),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Reply',
            style: TextStyle(fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: Icon(
            hasLiked ? Icons.thumb_up_alt : Icons.thumb_up_alt_outlined,
            size: 16,
            color:
                hasLiked ? Theme.of(context).colorScheme.primary : Colors.grey,
          ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
          onPressed: user == null
              ? null
              : () {
                  ref
                      .read(commentProvider)
                      .toggleLike(widget.comment.id, user.id);
                },
        ),
        if (widget.comment.likes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              '${widget.comment.likes.length}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
    if (difference.inHours < 24) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';

    return '${time.month}/${time.day}/${time.year}';
  }
}

class RepliesSection extends ConsumerWidget {
  final String parentId;
  final Function(Comment) onReply;

  const RepliesSection({
    super.key,
    required this.parentId,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repliesAsync = ref.watch(repliesStreamProvider(parentId));
    final isAdmin = ref.watch(isAdminProvider);
    final showRemoved = ref.watch(showRemovedCommentsProvider);

    return repliesAsync.when(
      data: (replies) {
        final filteredReplies = replies.where((r) {
          if (!r.isDeleted) return true;
          if (r.deletedByAdmin && isAdmin && showRemoved) return true;
          return false;
        }).toList();

        return Column(
          children: filteredReplies
              .map((reply) => CommentCard(
                    comment: reply,
                    onReply: onReply,
                    isReply: true,
                  ))
              .toList(),
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.all(8.0),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (e, s) => const Text('Could not load replies.'),
    );
  }
}
