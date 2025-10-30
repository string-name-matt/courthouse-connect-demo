import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'conditional.dart';
import 'question.dart';
import '../widgets/text_question_widget.dart';

class TextQuestionModel extends Question {
  TextQuestionModel({
    required int id,
    required String text,
    bool isRequired = false,
    Conditional? conditional,
  }) : super(
    id: id,
    text: text,
    type: "text",
    isRequired: isRequired,
    conditional: conditional,
  );

  @override
  Widget buildWidget({
    required WidgetRef ref,
    required Function(dynamic) onChanged,
    dynamic value,
  }) {
    return TextQuestionWidget(
      questionId: id,
      questionText: text,
      onChanged: onChanged,
      value: value,
    );
  }
}
