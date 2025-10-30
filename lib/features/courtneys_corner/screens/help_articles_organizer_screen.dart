// lib/screens/help_articles_organizer_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';
import '../providers/help_article_provider.dart';
import '../providers/help_category_provider.dart';
import '../widgets/editable_tree.dart';

class HelpArticlesOrganizerScreen extends ConsumerWidget {
  const HelpArticlesOrganizerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final articlesAsync = ref.watch(helpArticlesStreamProvider);
    final categoriesAsync = ref.watch(helpCategoriesStreamProvider);
    final isAdmin = ref.watch(isAdminProvider);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.blueGrey[800],
        title: const Text(
          "Help Articles Organizer",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Refresh",
            onPressed: () {
              ref.invalidate(helpArticlesStreamProvider);
              ref.invalidate(helpCategoriesStreamProvider);
            },
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blueGrey[50]!, Colors.grey[100]!],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.all(16),
            child: articlesAsync.when(
              data: (articles) {
                return categoriesAsync.when(
                  data: (categories) {
                    if (categories.isEmpty) {
                      return _buildEmptyState();
                    }
                    return EditableTree(
                      categories: categories,
                      articles: articles,
                      onRefresh: () {
                        ref.invalidate(helpArticlesStreamProvider);
                        ref.invalidate(helpCategoriesStreamProvider);
                      },
                    );
                  },
                  loading: () => _buildSkeleton(),
                  error: (e, _) => Center(child: Text("Error: $e")),
                );
              },
              loading: () => _buildSkeleton(),
              error: (e, _) => Center(child: Text("Error: $e")),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.inbox, size: 60, color: Colors.blueGrey),
          SizedBox(height: 12),
          Text(
            "No categories found.",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.generate(3, (index) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Container(
            height: 24,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );
      }),
    );
  }
}
