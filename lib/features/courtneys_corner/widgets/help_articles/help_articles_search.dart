import 'package:ch_connect/features/courtneys_corner/widgets/help_articles/recently_viewed_section.dart';
import 'package:ch_connect/features/courtneys_corner/widgets/help_articles/search_field.dart';
import 'package:ch_connect/features/courtneys_corner/widgets/help_articles/search_result_shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../utils/utils.dart';
import '../../controllers/search_controller.dart';
import '../../models/help_article_model.dart';
import '../../providers/category_provider.dart';
import '../../providers/help_article_provider.dart';
import '../../services/ai_help_article_search_service.dart';

final HelpSearchController _controller = HelpSearchController();

class HelpArticlesSearch extends ConsumerWidget {
  final void Function(HelpArticle, quill.QuillController) onArticleSelected;

  final TextEditingController _searchController = TextEditingController();

  HelpArticlesSearch({super.key, required this.onArticleSelected});

  void _submitSearch(WidgetRef ref) async {
    final searchText = _searchController.text.trim();
    if (searchText.isEmpty) return;

    ref.read(searchResultsProvider.notifier).clearSearch();
    ref.read(searchTextProvider.notifier).state = searchText;
    ref.read(searchResultsProvider.notifier).startSearch();
    ref.read(sessionMemoryProvider.notifier).addQuery(searchText);

    try {
      final aiSearch = AiHelpArticleSearchService(
          openAiApiKey: dotenv.env['OPENAI_API_KEY'] ?? '');
      final topResults = await aiSearch.searchArticles(searchText);

      // Batch fetch using repository method instead of individual calls
      final repo = ref.read(helpArticleRepositoryProvider);
      final articleIds = topResults.map((r) => r['docId'] as String).toList();
      final matchedArticles = await repo.getArticlesBatch(articleIds);

      ref.read(searchResultsProvider.notifier).updateResults(matchedArticles);
    } catch (e) {
      print(
          'ℹ️ AI search failed, falling back to enhanced traditional search: $e');
      // Fallback to enhanced traditional search if AI search fails
      final searchState = await ref.read(searchHelpArticlesProvider.future);
      ref
          .read(searchResultsProvider.notifier)
          .updateResults(searchState.results);
    }
  }

  void _onArticleSelected(HelpArticle article, WidgetRef ref) async {
    await addToViewedArticles(article.id);
    ref.invalidate(viewedArticlesProvider);
    final doc = quill.Document.fromJson(article.content);
    final controller = quill.QuillController(
      document: doc,
      selection: const TextSelection.collapsed(offset: 0),
    );
    onArticleSelected(article, controller);
  }

  void _clearSearch(WidgetRef ref) {
    _searchController.clear();
    ref.read(searchResultsProvider.notifier).clearSearch();
    ref.read(searchTextProvider.notifier).state = '';
    ref.read(sessionMemoryProvider.notifier).clearMemory();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchState = ref.watch(searchResultsProvider);
    final viewedArticlesAsync = ref.watch(viewedArticlesProvider);
    final categoryNames = ref.watch(categoryNamesProvider);
    final mobile = isMobile(context);

    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Padding(
              padding: EdgeInsets.only(right: mobile ? 0 : 280.0),
              child: Container(
                color: Colors.white,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    Center(
                      child: SizedBox(
                        width: mobile ? double.infinity : 800,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: mobile ? 20 : 40),
                          child: SearchField(
                            controller: _searchController,
                            firstName: "", // unused now
                            onSubmit: () => _submitSearch(ref),
                            onClear: () => _clearSearch(ref),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    RecentlyViewedSection(
                      controller: _controller,
                      onArticleSelected: onArticleSelected,
                    ),
                    const SizedBox(height: 25),
                    Expanded(
                      child: _buildSearchResults(
                          context, ref, searchState, categoryNames),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchResults(BuildContext context, WidgetRef ref,
      SearchState searchState, Map<String, String> categoryNames) {
    if (searchState.isLoading) return const SearchResultShimmer();

    if (!searchState.hasSearched) {
      return const Center(child: Text("Search for help articles above."));
    }
    if (searchState.results.isEmpty) {
      return const Center(child: Text("No articles found."));
    }

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: ListView.builder(
        itemCount: searchState.results.length,
        itemBuilder: (context, index) {
          final article = searchState.results[index];
          final category = categoryNames[article.categoryId] ?? 'Uncategorized';
          final subcategory = article.subcategoryId?.isNotEmpty == true
              ? ' > ${article.subcategoryId}'
              : '';

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 6),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            child: ListTile(
              onTap: () => _onArticleSelected(article, ref),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              title: Text(article.title,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                "$category$subcategory\n${article.description}",
                style: const TextStyle(fontSize: 12),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }
}
