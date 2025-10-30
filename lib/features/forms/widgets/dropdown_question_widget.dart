import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/form_state_provider.dart';

class DropdownQuestionWidget extends ConsumerWidget {
  final int questionId;
  final String questionText;
  final List<String> options;
  final Function(dynamic) onChanged;
  final String? value;

  const DropdownQuestionWidget({
    Key? key,
    required this.questionId,
    required this.questionText,
    required this.options,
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
        DropdownButtonFormField<String>(
          value: selectedValue,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            errorText: errorText,
          ),
          items: options
              .map<DropdownMenuItem<String>>(
                (option) => DropdownMenuItem(
                  value: option,
                  child: Text(option),
                ),
              )
              .toList(),
          onChanged: (val) {
            // Clear error when user changes the value
            ref.read(formStateProvider.notifier).updateError(questionId, null);
            onChanged(val);
          },
        ),
      ],
    );
  }
}
