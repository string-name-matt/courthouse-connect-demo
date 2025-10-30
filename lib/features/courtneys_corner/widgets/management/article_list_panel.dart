// article_list_panel.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/help_article_model.dart';
import '../../models/help_category_model.dart';
import 'article_management_card.dart';

/// Right panel showing articles with management capabilities
class ArticleListPanel extends StatefulWidget {
  final List<HelpArticle> articles;
  final List<HelpCategory> categories;
  final String searchQuery;
  final String? selectedCategoryId;
  final String? selectedSubcategoryId;

  const ArticleListPanel({
    super.key,
    required this.articles,
    required this.categories,
    required this.searchQuery,
    this.selectedCategoryId,
    this.selectedSubcategoryId,
  });

  @override
  State<ArticleListPanel> createState() => _ArticleListPanelState();
}

class _ArticleListPanelState extends State<ArticleListPanel> {
  String _sortBy = 'title'; // title, date, category

  @override
  Widget build(BuildContext context) {
    final filteredArticles = _getFilteredArticles();
    final sortedArticles = _sortArticles(filteredArticles);

    return Container(
      color: Colors.white,
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.article, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  _getHeaderText(filteredArticles.length),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                _buildSortDropdown(),
              ],
            ),
          ),

          // Article List
          Expanded(
            child: sortedArticles.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: sortedArticles.length,
                    itemBuilder: (context, index) {
                      final article = sortedArticles[index];
                      final category = widget.categories.firstWhere(
                        (c) => c.id == article.categoryId,
                        orElse: () => HelpCategory(
                          id: '',
                          name: 'Unknown',
                          order: 999,
                          createdAt: article.createdAt,
                          updatedAt: article.updatedAt,
                        ),
                      );

                      return ArticleManagementCard(
                        key: ValueKey(article.id),
                        article: article,
                        category: category,
                        categories: widget.categories,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  List<HelpArticle> _getFilteredArticles() {
    var filtered = widget.articles;

    // Filter by category
    if (widget.selectedCategoryId != null) {
      filtered = filtered
          .where((a) => a.categoryId == widget.selectedCategoryId)
          .toList();
    }

    // Filter by subcategory
    if (widget.selectedSubcategoryId != null) {
      filtered = filtered
          .where((a) => a.subcategoryId == widget.selectedSubcategoryId)
          .toList();
    }

    // Filter by search query
    if (widget.searchQuery.isNotEmpty) {
      final query = widget.searchQuery.toLowerCase();
      filtered = filtered.where((a) {
        return a.title.toLowerCase().contains(query) ||
            a.description.toLowerCase().contains(query) ||
            a.keywords.any((k) => k.toLowerCase().contains(query));
      }).toList();
    }

    return filtered;
  }

  List<HelpArticle> _sortArticles(List<HelpArticle> articles) {
    final sorted = [...articles];

    switch (_sortBy) {
      case 'title':
        sorted.sort((a, b) => a.title.compareTo(b.title));
        break;
      case 'date':
        sorted.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
        break;
      case 'category':
        sorted.sort((a, b) {
          final catCompare = a.categoryId.compareTo(b.categoryId);
          if (catCompare != 0) return catCompare;
          return a.categoryOrder.compareTo(b.categoryOrder);
        });
        break;
    }

    return sorted;
  }

  String _getHeaderText(int count) {
    if (widget.selectedCategoryId != null) {
      final category = widget.categories.firstWhere(
        (c) => c.id == widget.selectedCategoryId,
        orElse: () => HelpCategory(
          id: '',
          name: 'Unknown',
          order: 999,
          createdAt: Timestamp.now(),
          updatedAt: Timestamp.now(),
        ),
      );
      return '${category.name} ($count)';
    }

    if (widget.searchQuery.isNotEmpty) {
      return 'Search Results ($count)';
    }

    return 'All Articles ($count)';
  }

  Widget _buildSortDropdown() {
    return DropdownButton<String>(
      value: _sortBy,
      underline: const SizedBox(),
      items: const [
        DropdownMenuItem(value: 'title', child: Text('Sort: Title')),
        DropdownMenuItem(value: 'date', child: Text('Sort: Date')),
        DropdownMenuItem(value: 'category', child: Text('Sort: Category')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() => _sortBy = value);
        }
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.searchQuery.isNotEmpty
                ? Icons.search_off
                : Icons.article_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            widget.searchQuery.isNotEmpty
                ? 'No articles match your search'
                : 'No articles found',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }
}
