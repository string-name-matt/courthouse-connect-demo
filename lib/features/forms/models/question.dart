// lib/features/forms/models/question.dart

import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'conditional.dart';

abstract class Question {
  final int id;
  final String text;
  final bool isRequired;
  final String type;
  final Conditional? conditional;

  Question({
    required this.id,
    required this.text,
    required this.isRequired,
    required this.type,
    this.conditional,
  });

  Widget buildWidget({required WidgetRef ref, required Function(dynamic) onChanged, dynamic value});
}
