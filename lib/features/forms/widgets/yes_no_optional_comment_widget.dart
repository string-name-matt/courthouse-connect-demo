import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/form_state_provider.dart';

class YesNoOptionalCommentWidget extends ConsumerStatefulWidget {
  final int questionId;
  final String questionText;
  final Function(dynamic) onChanged;
  final Map<String, dynamic>? value;

  const YesNoOptionalCommentWidget({
    Key? key,
    required this.questionId,
    required this.questionText,
    required this.onChanged,
    this.value,
  }) : super(key: key);

  @override
  _YesNoOptionalCommentWidgetState createState() =>
      _YesNoOptionalCommentWidgetState();
}

class _YesNoOptionalCommentWidgetState
    extends ConsumerState<YesNoOptionalCommentWidget> {
  bool _isCommentVisible = false;
  late TextEditingController _commentController;

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController(text: widget.value?['comment']);
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String? selectedValue = widget.value?['answer'];
    String? comment = widget.value?['comment'];
    final formState = ref.watch(formStateProvider);
    String? errorText = formState.errors[widget.questionId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.questionText),
        Row(
          children: [
            Expanded(
              child: RadioListTile<String>(
                title: const Text('Yes'),
                value: 'yes',
                groupValue: selectedValue,
                onChanged: (val) {
                  // Clear error when the value changes
                  ref
                      .read(formStateProvider.notifier)
                      .updateError(widget.questionId, null);
                  widget.onChanged({'answer': val, 'comment': comment});
                },
              ),
            ),
            Expanded(
              child: RadioListTile<String>(
                title: const Text('No'),
                value: 'no',
                groupValue: selectedValue,
                onChanged: (val) {
                  // Clear error when the value changes
                  ref
                      .read(formStateProvider.notifier)
                      .updateError(widget.questionId, null);
                  widget.onChanged({'answer': val, 'comment': comment});
                },
              ),
            ),
            // Icon to toggle comment visibility
            IconButton(
              icon: const Icon(Icons.comment),
              tooltip: 'Add comment',
              onPressed: () {
                setState(() {
                  _isCommentVisible = !_isCommentVisible;
                });
              },
            ),
          ],
        ),
        // Manually display the error text below the yes/no options
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              errorText,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.error, fontSize: 12),
            ),
          ),
        // Show the comment text field only if _isCommentVisible is true
        if (_isCommentVisible)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: TextField(
              maxLines: 4,
              minLines: 2,
              decoration: const InputDecoration(
                labelText: 'Comment',
                border: OutlineInputBorder(),
                errorText: null, // No need to apply errorText here again
              ),
              controller: _commentController,
              onChanged: (val) {
                widget.onChanged({'answer': selectedValue, 'comment': val});
              },
            ),
          ),
      ],
    );
  }
}
