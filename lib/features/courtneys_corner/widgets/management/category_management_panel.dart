// category_management_panel.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/help_article_model.dart';
import '../../models/help_category_model.dart';
import '../../services/category_admin_service.dart';
import 'category_tree_item.dart';

/// Left panel for managing categories and subcategories
class CategoryManagementPanel extends StatefulWidget {
  final List<HelpCategory> categories;
  final List<HelpArticle> articles;
  final Function(String?) onCategorySelected;
  final String? selectedCategoryId;

  const CategoryManagementPanel({
    super.key,
    required this.categories,
    required this.articles,
    required this.onCategorySelected,
    this.selectedCategoryId,
  });

  @override
  State<CategoryManagementPanel> createState() =>
      _CategoryManagementPanelState();
}

class _CategoryManagementPanelState extends State<CategoryManagementPanel> {
  final TextEditingController _newCategoryController = TextEditingController();
  bool _showAddCategory = false;

  @override
  void dispose() {
    _newCategoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sortedCategories = [...widget.categories]
      ..sort((a, b) => a.order.compareTo(b.order));

    return Container(
      color: Colors.grey.shade50,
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
                const Icon(Icons.folder_open, color: Colors.blue),
                const SizedBox(width: 8),
                const Text(
                  'Categories',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  tooltip: 'Add Category',
                  onPressed: () {
                    setState(() => _showAddCategory = !_showAddCategory);
                  },
                ),
              ],
            ),
          ),

          // Add Category Input
          if (_showAddCategory)
            Container(
              padding: const EdgeInsets.all(12),
              color: Colors.blue.shade50,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newCategoryController,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'New category name',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      onSubmitted: (_) => _createCategory(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.check, color: Colors.green),
                    onPressed: _createCategory,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () {
                      setState(() {
                        _showAddCategory = false;
                        _newCategoryController.clear();
                      });
                    },
                  ),
                ],
              ),
            ),

          // Category List
          Expanded(
            child: sortedCategories.isEmpty
                ? _buildEmptyState()
                : ReorderableListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: sortedCategories.length,
                    onReorder: (oldIndex, newIndex) {
                      _reorderCategories(sortedCategories, oldIndex, newIndex);
                    },
                    itemBuilder: (context, index) {
                      final category = sortedCategories[index];
                      final articleCount = widget.articles
                          .where((a) => a.categoryId == category.id)
                          .length;

                      return CategoryTreeItem(
                        key: ValueKey(category.id),
                        category: category,
                        articleCount: articleCount,
                        isSelected: widget.selectedCategoryId == category.id,
                        onTap: () => widget.onCategorySelected(category.id),
                        onRefresh: () => setState(() {}),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_off, size: 64, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No categories yet',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {
              setState(() => _showAddCategory = true);
            },
            icon: const Icon(Icons.add),
            label: const Text('Create your first category'),
          ),
        ],
      ),
    );
  }

  Future<void> _createCategory() async {
    final name = _newCategoryController.text.trim();
    if (name.isEmpty) return;

    try {
      await CategoryAdminService.createCategory(
        'courthouse_club_fitness',
        name,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Category "$name" created')),
        );
        setState(() {
          _showAddCategory = false;
          _newCategoryController.clear();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error creating category: $e')),
        );
      }
    }
  }

  Future<void> _reorderCategories(
    List<HelpCategory> categories,
    int oldIndex,
    int newIndex,
  ) async {
    if (newIndex > oldIndex) newIndex--;

    final updated = List<HelpCategory>.from(categories);
    final moved = updated.removeAt(oldIndex);
    updated.insert(newIndex, moved);

    try {
      await CategoryAdminService.updateCategoryOrder(
        'courthouse_club_fitness',
        updated.map((c) => c.id).toList(),
      );

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error reordering categories: $e')),
        );
      }
    }
  }
}
