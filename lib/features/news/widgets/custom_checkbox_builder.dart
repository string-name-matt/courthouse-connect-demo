// lib/features/home/screens/home/news/widgets/custom_checkbox_builder.dart

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

/// A custom checkbox builder for the Quill editor.
class CustomCheckboxBuilder extends quill.QuillCheckboxBuilder {
  @override
  Widget build({
    required BuildContext context,
    required bool isChecked,
    required void Function(bool) onChanged,
  }) {
    return Checkbox(
      value: isChecked,
      onChanged: (value) {
        if (value != null) {
          onChanged(value);
        }
      },
      activeColor: Colors.blueGrey,
    );
  }
}
