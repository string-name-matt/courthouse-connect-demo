import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NotesWidget extends ConsumerWidget {
  final int questionId;
  final String questionText;
  final Function(dynamic) onChanged;
  final String? value;

  const NotesWidget({
    Key? key,
    required this.questionId,
    required this.questionText,
    required this.onChanged,
    this.value,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    TextEditingController controller = TextEditingController(text: value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(questionText),
        TextField(
          controller: controller,
          maxLines: null,
          decoration: const InputDecoration(
            border: const OutlineInputBorder(),
          ),
          onChanged: (val) {
            onChanged(val);
          },
        ),
      ],
    );
  }
}
