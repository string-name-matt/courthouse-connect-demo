import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'conditional.dart';
import 'question.dart';
import '../widgets/number_question_widget.dart';

class NumberQuestionModel extends Question {
  NumberQuestionModel({
    required int id,
    required String text,
    bool isRequired = false,
    Conditional? conditional,
  }) : super(
    id: id,
    text: text,
    type: "number",
    isRequired: isRequired,
    conditional: conditional,
  );

  @override
  Widget buildWidget({
    required WidgetRef ref,
    required Function(dynamic) onChanged,
    dynamic value,
  }) {
    return NumberQuestionWidget(
      questionId: id,
      questionText: text,
      onChanged: onChanged,
      value: value,
    );
  }
}
