import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/help_article_model.dart';
import '../models/help_category_model.dart';

final organizerDraftProvider =
    StateNotifierProvider<OrganizerDraftNotifier, OrganizerDraftState>(
  (ref) => OrganizerDraftNotifier(),
);

class OrganizerDraftState {
  final List<HelpCategory> categories;
  final List<HelpArticle> articles;

  const OrganizerDraftState({
    required this.categories,
    required this.articles,
  });

  OrganizerDraftState copyWith({
    List<HelpCategory>? categories,
    List<HelpArticle>? articles,
  }) {
    return OrganizerDraftState(
      categories: categories ?? this.categories,
      articles: articles ?? this.articles,
    );
  }
}

class OrganizerDraftNotifier extends StateNotifier<OrganizerDraftState> {
  OrganizerDraftNotifier()
      : super(const OrganizerDraftState(categories: [], articles: []));

  void loadInitialData(List<HelpCategory> cats, List<HelpArticle> arts) {
    state = OrganizerDraftState(
      categories: cats,
      articles: arts,
    );
  }

  void updateCategories(List<HelpCategory> newCategories) {
    state = state.copyWith(categories: newCategories);
  }

  void updateArticles(List<HelpArticle> newArticles) {
    state = state.copyWith(articles: newArticles);
  }

  void renameCategory(String categoryId, String newName) {
    final updated = state.categories.map((cat) {
      if (cat.id == categoryId) {
        return cat.copyWith(name: newName);
      }
      return cat;
    }).toList();

    state = state.copyWith(categories: updated);
  }

  void moveArticle({
    required String articleId,
    required String newCategoryId,
    String? newSubcategoryId,
    String? newSubSubcategoryId,
  }) {
    final updated = state.articles.map((a) {
      if (a.id == articleId) {
        return a.copyWith(
          categoryId: newCategoryId,
          subcategoryId: newSubcategoryId,
          subSubcategoryId: newSubSubcategoryId,
        );
      }
      return a;
    }).toList();

    state = state.copyWith(articles: updated);
  }

  void updateArticle(HelpArticle updated) {
    state = state.copyWith(
      articles: [
        for (final article in state.articles)
          if (article.id == updated.id) updated else article,
      ],
    );
  }
}
