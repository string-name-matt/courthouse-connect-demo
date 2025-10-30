// lib/screens/article_organizer_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import '../providers/help_article_provider.dart';
import '../providers/help_category_provider.dart';
import '../widgets/editable_tree.dart';

class ArticleOrganizerScreen extends ConsumerWidget {
  const ArticleOrganizerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncCategories = ref.watch(helpCategoriesStreamProvider);
    final asyncArticles = ref.watch(helpArticlesStreamProvider);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            Expanded(
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: _buildContent(
                      context, asyncCategories, asyncArticles, ref),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.folder_special_rounded,
            size: 32, color: Colors.blueGrey),
        const SizedBox(width: 12),
        Text(
          "Help Articles Organizer",
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildContent(
    BuildContext context,
    AsyncValue<List<HelpCategory>> asyncCategories,
    AsyncValue<List<HelpArticle>> asyncArticles,
    WidgetRef ref,
  ) {
    return asyncCategories.when(
      data: (categories) {
        return asyncArticles.when(
          data: (articles) {
            if (categories.isEmpty) {
              return _buildEmptyState(context);
            }
            return EditableTree(
              categories: categories,
              articles: articles,
              onRefresh: () {
                ref.invalidate(helpCategoriesStreamProvider);
                ref.invalidate(helpArticlesStreamProvider);
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text("Error loading articles: $e")),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text("Error loading categories: $e")),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_off, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            "No categories found",
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            "Use the organizer to add categories and structure your knowledge base.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
