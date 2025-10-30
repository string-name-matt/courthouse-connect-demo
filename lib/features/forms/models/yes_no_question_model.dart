import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'conditional.dart';
import 'question.dart';
import '../widgets/yes_no_question_widget.dart';

class YesNoQuestionModel extends Question {
  YesNoQuestionModel({
    required int id,
    required String text,
    bool isRequired = false,
    Conditional? conditional,
  }) : super(
    id: id,
    text: text,
    type: "yes_no",
    isRequired: isRequired,
    conditional: conditional,
  );

  @override
  Widget buildWidget({
    required WidgetRef ref,
    required Function(dynamic) onChanged,
    dynamic value,
  }) {
    return YesNoQuestionWidget(
      questionId: id,
      questionText: text,
      onChanged: onChanged,
      value: value,
    );
  }
}
