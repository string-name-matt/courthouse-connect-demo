import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../controllers/search_controller.dart';
import '../../providers/help_article_provider.dart';

class SearchHeader extends ConsumerWidget {
  final HelpSearchController controller;
  final bool hasSearched;

  const SearchHeader({
    super.key,
    required this.controller,
    required this.hasSearched,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchState = ref.watch(searchResultsProvider);
    final mobile = MediaQuery.of(context).size.width < 600;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: mobile ? 20 : 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          SizedBox(
            width: mobile ? double.infinity : 800,
            child: TextField(
              controller: controller.searchController
                ..text = ref.watch(searchTextProvider),
              onSubmitted: (_) => controller.submitSearch(ref),
              decoration: InputDecoration(
                hintText: "Search help articles...",
                hintStyle: TextStyle(fontSize: mobile ? 14 : 16),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (controller.searchController.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => controller.clearSearch(ref, ""),
                      ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => controller.submitSearch(ref),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (searchState.hasSearched && searchState.results.isEmpty)
            const Text(
              "No articles found. Try another search.",
              style: TextStyle(color: Colors.grey),
            ),
        ],
      ),
    );
  }
}
