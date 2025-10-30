// lib/features/forms/models/conditional.dart

class Conditional {
  final int questionId;
  final String value;

  Conditional({
    required this.questionId,
    required this.value,
  });

  factory Conditional.fromMap(Map<String, dynamic> map) {
    return Conditional(
      questionId: map['question_id'],
      value: map['value'],
    );
  }
}
