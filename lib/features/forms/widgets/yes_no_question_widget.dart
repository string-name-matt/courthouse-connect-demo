import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/form_state_provider.dart';

class YesNoQuestionWidget extends ConsumerWidget {
  final int questionId;
  final String questionText;
  final Function(dynamic) onChanged;
  final String? value;

  const YesNoQuestionWidget({
    Key? key,
    required this.questionId,
    required this.questionText,
    required this.onChanged,
    this.value,
  }) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String? selectedValue = value;

    // Read error message from formState
    final formState = ref.watch(formStateProvider);
    String? errorText = formState.errors[questionId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(questionText),
        Row(
          children: [
            Expanded(
              child: RadioListTile<String>(
                title: const Text('Yes'),
                value: 'yes',
                groupValue: selectedValue,
                onChanged: (val) {
                  // Clear error when user changes the value
                  ref
                      .read(formStateProvider.notifier)
                      .updateError(questionId, null);
                  onChanged(val);
                },
              ),
            ),
            Expanded(
              child: RadioListTile<String>(
                title: const Text('No'),
                value: 'no',
                groupValue: selectedValue,
                onChanged: (val) {
                  ref
                      .read(formStateProvider.notifier)
                      .updateError(questionId, null);
                  onChanged(val);
                },
              ),
            ),
          ],
        ),
        if (errorText != null)
          Text(
            errorText,
            style: const TextStyle(color: Colors.red),
          ),
      ],
    );
  }
}
