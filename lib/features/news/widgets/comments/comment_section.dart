import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../authentication/providers/user_provider.dart';
import '../../models/article_model.dart';
import '../../models/comment_model.dart';
import '../../providers/comment_provider.dart';
import 'comment_card.dart';
import 'comment_input_field.dart';

final replyingToCommentProvider =
    StateProvider.autoDispose<Comment?>((ref) => null);

final showRemovedCommentsProvider =
    StateProvider.autoDispose<bool>((ref) => false);

class CommentSection extends ConsumerStatefulWidget {
  final Article article;

  const CommentSection({super.key, required this.article});

  @override
  ConsumerState<CommentSection> createState() => _CommentSectionState();
}

class _CommentSectionState extends ConsumerState<CommentSection> {
  final FocusNode _commentFocusNode = FocusNode();

  @override
  void dispose() {
    FocusManager.instance.primaryFocus?.unfocus();
    _commentFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(commentsStreamProvider(widget.article.id));
    final isDeveloper = ref.watch(isDeveloperProvider);
    final showRemoved = ref.watch(showRemovedCommentsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            // ▲ draggable handle
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 12),

            // ▲ header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Comments',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                if (isDeveloper)
                  Row(
                    children: [
                      const Text('Show Removed',
                          style: TextStyle(fontSize: 12)),
                      Switch(
                        value: showRemoved,
                        onChanged: (val) => ref
                            .read(showRemovedCommentsProvider.notifier)
                            .state = val,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 8),

            // ▲ comment list (or loading / error)
            Expanded(
              child: commentsAsync.when(
                data: (comments) {
                  // Filter comments based on user role and toggle state
                  final filteredComments = comments.where((c) {
                    if (!c.isDeleted) return true; // Always show non-deleted
                    if (c.deletedByAdmin && isDeveloper && showRemoved) {
                      return true; // Show admin-deleted if admin and toggled on
                    }
                    return false; // Hide all other deleted comments
                  }).toList();

                  if (filteredComments.isEmpty) {
                    return const Center(
                      child: Text('Be the first to comment.'),
                    );
                  }
                  return ListView.builder(
                    itemCount: filteredComments.length,
                    padding: EdgeInsets.zero,
                    itemBuilder: (context, i) {
                      return CommentCard(
                        comment: filteredComments[i],
                        onReply: (comment) {
                          ref.read(replyingToCommentProvider.notifier).state =
                              comment;
                          _commentFocusNode.requestFocus();
                        },
                      );
                    },
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(),
                ),
                error: (error, stack) {
                  // print full error (including the index-creation URL)
                  print('Error loading comments: $error');
                  return Center(
                    child: Text(
                      'Unable to load comments.',
                      style: TextStyle(color: Colors.red[700]),
                    ),
                  );
                },
              ),
            ),

            const Divider(height: 1),

            // ▼ input at bottom
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: CommentInputField(
                articleId: widget.article.id,
                focusNode: _commentFocusNode,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
