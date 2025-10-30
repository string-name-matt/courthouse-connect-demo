import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'conditional.dart';
import 'question.dart';
import '../widgets/dropdown_question_widget.dart';

class DropdownQuestionModel extends Question {
  final List<String> options;

  DropdownQuestionModel({
    required int id,
    required String text,
    required this.options,
    bool isRequired = false,
    Conditional? conditional,
  }) : super(
    id: id,
    text: text,
    type: "dropdown",
    isRequired: isRequired,
    conditional: conditional,
  );

  @override
  Widget buildWidget({
    required WidgetRef ref,
    required Function(dynamic) onChanged,
    dynamic value,
  }) {
    return DropdownQuestionWidget(
      questionId: id,
      questionText: text,
      options: options,
      onChanged: onChanged,
      value: value,
    );
  }
}
