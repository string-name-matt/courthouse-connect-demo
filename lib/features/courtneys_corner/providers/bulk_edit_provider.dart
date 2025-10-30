import 'package:flutter_riverpod/flutter_riverpod.dart';

class BulkEditState {
  final bool isEnabled;
  final Set<String> selectedArticleIds;

  const BulkEditState({
    this.isEnabled = false,
    this.selectedArticleIds = const {},
  });

  BulkEditState copyWith({
    bool? isEnabled,
    Set<String>? selectedArticleIds,
  }) {
    return BulkEditState(
      isEnabled: isEnabled ?? this.isEnabled,
      selectedArticleIds: selectedArticleIds ?? this.selectedArticleIds,
    );
  }

  bool get hasSelectedArticles => selectedArticleIds.isNotEmpty;
  int get selectedCount => selectedArticleIds.length;
}

class BulkEditNotifier extends StateNotifier<BulkEditState> {
  BulkEditNotifier() : super(const BulkEditState());

  void toggleBulkEditMode() {
    if (state.isEnabled) {
      // Disable bulk edit and clear selections
      state = const BulkEditState();
    } else {
      // Enable bulk edit mode
      state = state.copyWith(isEnabled: true);
    }
  }

  void toggleArticleSelection(String articleId) {
    if (!state.isEnabled) return;

    final newSelection = Set<String>.from(state.selectedArticleIds);
    if (newSelection.contains(articleId)) {
      newSelection.remove(articleId);
    } else {
      newSelection.add(articleId);
    }

    state = state.copyWith(selectedArticleIds: newSelection);
  }

  void selectAllArticles(List<String> articleIds) {
    if (!state.isEnabled) return;
    state = state.copyWith(selectedArticleIds: Set<String>.from(articleIds));
  }

  void clearSelection() {
    if (!state.isEnabled) return;
    state = state.copyWith(selectedArticleIds: {});
  }

  void exitBulkEditMode() {
    state = const BulkEditState();
  }
}

final bulkEditProvider = StateNotifierProvider<BulkEditNotifier, BulkEditState>(
  (ref) => BulkEditNotifier(),
);