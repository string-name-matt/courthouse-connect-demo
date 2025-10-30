import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/form_state_provider.dart';

class TextQuestionWidget extends ConsumerStatefulWidget {
  final int questionId;
  final String questionText;
  final Function(dynamic) onChanged;
  final String? value;

  const TextQuestionWidget({
    Key? key,
    required this.questionId,
    required this.questionText,
    required this.onChanged,
    this.value,
  }) : super(key: key);

  @override
  _TextQuestionWidgetState createState() => _TextQuestionWidgetState();
}

class _TextQuestionWidgetState extends ConsumerState<TextQuestionWidget> {
  late TextEditingController controller;

  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: widget.value ?? '');
  }

  @override
  void didUpdateWidget(covariant TextQuestionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Only update the controller if the new value is different from what’s in the controller
    if (oldWidget.value != widget.value && controller.text != widget.value) {
      controller.text = widget.value ?? '';
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final formState = ref.watch(formStateProvider);
    String? errorText = formState.errors[widget.questionId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.questionText),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines:
              widget.questionText.toLowerCase().contains("describe") ? 4 : 1,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            errorText: errorText,
            hintText: widget.questionText,
          ),
          onChanged: (val) {
            setState(() {}); // <--- force rebuild to reflect cleared error
            ref
                .read(formStateProvider.notifier)
                .updateError(widget.questionId, null);
            widget.onChanged(val);
          },
        ),
      ],
    );
  }
}
