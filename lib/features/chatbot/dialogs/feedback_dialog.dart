// lib/features/chat/dialogs/feedback_dialog.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/message_model.dart' as model;
import '../../../providers/app_user_provider.dart';

enum FeedbackType { positive, negative, report }

class FeedbackDialog extends ConsumerStatefulWidget {
  const FeedbackDialog({
    Key? key,
    required this.message,
    required this.feedbackType,
  }) : super(key: key);

  final model.Message message;
  final FeedbackType feedbackType;

  @override
  ConsumerState<FeedbackDialog> createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends ConsumerState<FeedbackDialog> {
  final _controller = TextEditingController();
  bool _isLoading = false;

  // Helper to get the title based on feedback type
  String get _title {
    switch (widget.feedbackType) {
      case FeedbackType.positive:
        return 'Glad We Could Help!';
      case FeedbackType.negative:
        return 'What Went Wrong?';
      case FeedbackType.report:
        return 'Report an Issue';
    }
  }

  // Helper to get the appropriate icon
  IconData get _icon {
    switch (widget.feedbackType) {
      case FeedbackType.positive:
        return Icons.favorite_rounded;
      case FeedbackType.negative:
        return Icons.sentiment_dissatisfied_rounded;
      case FeedbackType.report:
        return Icons.warning_amber_rounded;
    }
  }

  // Helper to get the icon's color
  Color get _iconColor {
    switch (widget.feedbackType) {
      case FeedbackType.positive:
        return Colors.green;
      case FeedbackType.negative:
        return Colors.orange;
      case FeedbackType.report:
        return Colors.red;
    }
  }

  String get _hintText {
    switch (widget.feedbackType) {
      case FeedbackType.positive:
        return 'What did you like about this response? (Optional)';
      case FeedbackType.negative:
        return 'How could this response be improved?';
      case FeedbackType.report:
        return 'Please describe the issue (e.g., inaccurate, inappropriate).';
    }
  }

  // NEW: Method to handle the submission to Firestore
  Future<void> _submitFeedback() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final appUser = ref.read(appUserProvider);
      final userId = appUser.user?.id ?? 'unknown_user';
      final feedbackTypeString = widget.feedbackType.toString().split('.').last;

      // --- CHANGED HERE: Updated to the correct nested collection path ---
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('flagged_messages') // Use the nested collection
          .add({
        'originalMessage': widget.message.content,
        'messageId': widget.message.id,
        'feedbackType': feedbackTypeString,
        'userComments': _controller.text,
        'userId': userId,
        'timestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thank you for your feedback!')),
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit feedback: $e')),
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
    return AlertDialog(
      // CHANGED: Added a Row with an Icon for a nicer title
      title: Row(
        children: [
          Icon(_icon, color: _iconColor),
          const SizedBox(width: 12),
          Text(_title),
        ],
      ),
      // CHANGED: The content is now wrapped in a SizedBox to constrain its width
      content: SizedBox(
        width: 500,
        // This is the key to preventing it from stretching on desktop
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Message:',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                // Ensures the container fills the SizedBox
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(
                  widget.message.content,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontStyle: FontStyle.italic,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: _hintText,
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitFeedback,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Submit'),
        ),
      ],
    );
  }
}
