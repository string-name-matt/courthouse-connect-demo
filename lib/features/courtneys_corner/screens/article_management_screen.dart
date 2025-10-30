// article_management_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import '../providers/help_article_provider.dart';
import '../providers/help_category_provider.dart';
import '../widgets/management/category_management_panel.dart';
import '../widgets/management/article_list_panel.dart';
import '../widgets/management/management_stats_bar.dart';
import '../dialogs/add_help_article_dialog.dart';

/// Comprehensive article management screen for admins
/// Provides unified interface for managing categories, subcategories, and articles
class ArticleManagementScreen extends ConsumerStatefulWidget {
  const ArticleManagementScreen({super.key});

  @override
  ConsumerState<ArticleManagementScreen> createState() =>
      _ArticleManagementScreenState();
}

class _ArticleManagementScreenState
    extends ConsumerState<ArticleManagementScreen> {
  String? _selectedCategoryId;
  String? _selectedSubcategoryId;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    final isAdmin = ref.watch(isAdminProvider);

    if (!isAdmin) {
      return const Scaffold(
        body: Center(
          child: Text('Admin access required'),
        ),
      );
    }

    final categoriesAsync = ref.watch(helpCategoriesStreamProvider);
    final articlesAsync = ref.watch(helpArticlesManagementProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Article Management"),
        backgroundColor: Colors.white,
        elevation: 1,
        actions: [
          // Search bar
          if (!isMobile)
            SizedBox(
              width: 300,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search articles...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                ),
              ),
            ),
          // Add Article Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: ElevatedButton.icon(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const AddHelpArticleDialog(),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Add Article'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
        ],
      ),
      body: categoriesAsync.when(
        data: (categories) => articlesAsync.when(
          data: (articles) => _buildContent(
            context,
            isMobile,
            categories,
            articles,
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading articles: $err')),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading categories: $err')),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    bool isMobile,
    List<HelpCategory> categories,
    List<HelpArticle> articles,
  ) {
    if (isMobile) {
      // Mobile: Stack layout with tabs
      return Column(
        children: [
          ManagementStatsBar(
            totalCategories: categories.length,
            totalArticles: articles.length,
          ),
          Expanded(
            child: DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Categories', icon: Icon(Icons.folder)),
                      Tab(text: 'Articles', icon: Icon(Icons.article)),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        CategoryManagementPanel(
                          categories: categories,
                          articles: articles,
                          onCategorySelected: (categoryId) {
                            setState(() => _selectedCategoryId = categoryId);
                          },
                          selectedCategoryId: _selectedCategoryId,
                        ),
                        ArticleListPanel(
                          articles: articles,
                          categories: categories,
                          searchQuery: _searchQuery,
                          selectedCategoryId: _selectedCategoryId,
                          selectedSubcategoryId: _selectedSubcategoryId,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // Desktop: Side-by-side layout
    return Column(
      children: [
        ManagementStatsBar(
          totalCategories: categories.length,
          totalArticles: articles.length,
        ),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left panel: Categories
              SizedBox(
                width: 400,
                child: CategoryManagementPanel(
                  categories: categories,
                  articles: articles,
                  onCategorySelected: (categoryId) {
                    setState(() => _selectedCategoryId = categoryId);
                  },
                  selectedCategoryId: _selectedCategoryId,
                ),
              ),
              const VerticalDivider(width: 1),
              // Right panel: Articles
              Expanded(
                child: ArticleListPanel(
                  articles: articles,
                  categories: categories,
                  searchQuery: _searchQuery,
                  selectedCategoryId: _selectedCategoryId,
                  selectedSubcategoryId: _selectedSubcategoryId,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
