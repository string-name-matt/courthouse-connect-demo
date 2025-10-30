import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/comment_model.dart';
import '../../providers/comment_provider.dart';
import 'comment_section.dart';

class CommentInputField extends ConsumerStatefulWidget {
  final String articleId;
  final FocusNode focusNode;

  const CommentInputField({
    super.key,
    required this.articleId,
    required this.focusNode,
  });

  @override
  _CommentInputFieldState createState() => _CommentInputFieldState();
}

class _CommentInputFieldState extends ConsumerState<CommentInputField> {
  final _controller = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    if (_controller.text.trim().isEmpty) {
      return;
    }
    setState(() {
      _isLoading = true;
    });

    final replyingTo = ref.read(replyingToCommentProvider);
    try {
      await ref.read(commentProvider).addComment(
            widget.articleId,
            _controller.text.trim(),
            parentId: replyingTo?.parentId ?? replyingTo?.id,
          );
      _controller.clear();
      ref.read(replyingToCommentProvider.notifier).state = null;
      widget.focusNode.unfocus();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error posting comment: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final replyingTo = ref.watch(replyingToCommentProvider);

    ref.listen<Comment?>(replyingToCommentProvider, (previous, next) {
      if (next != null && (previous != next)) {
        final mention = next.authorName.replaceAll(' ', '');
        _controller.text = '@$mention ';
        _controller.selection = TextSelection.fromPosition(
            TextPosition(offset: _controller.text.length));
      }
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (replyingTo != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.blueGrey.withOpacity(0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'Replying to ${replyingTo.authorName}',
                  style: TextStyle(
                      color: Colors.blueGrey.shade800,
                      fontSize: 12,
                      fontWeight: FontWeight.w500),
                ),
                const Spacer(),
                InkWell(
                  onTap: () {
                    ref.read(replyingToCommentProvider.notifier).state = null;
                    _controller.clear();
                  },
                  child: const Icon(Icons.close, size: 16, color: Colors.grey),
                )
              ],
            ),
          ),
        TextField(
          focusNode: widget.focusNode,
          controller: _controller,
          decoration: InputDecoration(
            hintText: 'Add a comment...',
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
              borderRadius: replyingTo != null
                  ? const BorderRadius.only(
                      bottomLeft: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    )
                  : BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            suffixIcon: _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _submitComment,
                  ),
          ),
          onSubmitted: (_) => _submitComment(),
        ),
      ],
    );
  }
}