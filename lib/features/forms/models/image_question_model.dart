import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/image_question_widget.dart';
import 'conditional.dart';
import 'question.dart';

class ImageQuestionModel extends Question {
  ImageQuestionModel({
    required int id,
    required String text,
    bool isRequired = false,
    Conditional? conditional,
  }) : super(
          id: id,
          text: text,
          type: 'image',
          isRequired: isRequired,
          conditional: conditional,
        );

  @override
  Widget buildWidget({
    required WidgetRef ref,
    required Function(dynamic) onChanged,
    dynamic value,
  }) {
    return ImageQuestionWidget(
      questionId: id,
      questionText: text,
      onChanged: onChanged,
      value: value,
    );
  }
}
