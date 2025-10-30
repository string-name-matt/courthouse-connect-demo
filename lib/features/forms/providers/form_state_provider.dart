// lib/features/forms/providers/form_state_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

class FormStateModel {
  final Map<int, dynamic> responses;
  Map<int, String> errors = {};

  FormStateModel({required this.responses, required this.errors});

  FormStateModel copyWith({
    Map<int, dynamic>? responses,
    Map<int, String?>? errors,
  }) {
    return FormStateModel(
      responses: responses ?? this.responses,
      errors: (errors ?? this.errors)
          .map((key, value) => MapEntry(key, value ?? '')),
    );
  }

  bool get hasUnsavedChanges => responses.isNotEmpty;
}

class FormStateNotifier extends StateNotifier<FormStateModel> {
  FormStateNotifier() : super(FormStateModel(responses: {}, errors: {}));

  void updateResponse(int questionId, dynamic value) {
    state = state.copyWith(
      responses: {...state.responses, questionId: value},
    );
  }

  void clearResponses() {
    state = FormStateModel(responses: {}, errors: {});
  }

  void updateError(int questionId, String? error) {
    final newErrors = {...state.errors};
    if (error == null) {
      newErrors.remove(questionId); // ensure it removes the error
    } else {
      newErrors[questionId] = error;
    }

    state = state.copyWith(errors: newErrors);
  }

  void clearErrors() {
    state = state.copyWith(errors: {});
  }
}

final formStateProvider =
    StateNotifierProvider<FormStateNotifier, FormStateModel>(
  (ref) => FormStateNotifier(),
);
