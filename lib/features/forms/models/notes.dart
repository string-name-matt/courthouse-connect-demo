import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'conditional.dart';
import 'question.dart';
import '../widgets/notes_widget.dart';

class NotesModel extends Question {
  NotesModel({
    required int id,
    required String text,
    bool isRequired = false,
    Conditional? conditional,
  }) : super(
    id: id,
    text: text,
    type: "notes",
    isRequired: isRequired,
    conditional: conditional,
  );

  @override
  Widget buildWidget({
    required WidgetRef ref,
    required Function(dynamic) onChanged,
    dynamic value,
  }) {
    return NotesWidget(
      questionId: id,
      questionText: text,
      onChanged: onChanged,
      value: value,
    );
  }
}
