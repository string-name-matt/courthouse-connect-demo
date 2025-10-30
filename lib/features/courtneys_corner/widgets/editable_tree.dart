// lib/widgets/editable_tree.dart
import 'package:flutter/material.dart';

import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import '../services/help_category_service.dart';

class EditableTree extends StatefulWidget {
  final List<HelpCategory> categories;
  final List<HelpArticle> articles;
  final VoidCallback onRefresh;

  const EditableTree({
    super.key,
    required this.categories,
    required this.articles,
    required this.onRefresh,
  });

  @override
  State<EditableTree> createState() => _EditableTreeState();
}

class _EditableTreeState extends State<EditableTree> {
  final Map<String, TextEditingController> _categoryControllers = {};
  final Map<String, bool> _isEditingCategory = {};

  @override
  void initState() {
    super.initState();
    for (final category in widget.categories) {
      _categoryControllers[category.id] =
          TextEditingController(text: category.name);
      _isEditingCategory[category.id] = false;
    }
  }

  @override
  void dispose() {
    for (final controller in _categoryControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _renameCategory(HelpCategory category) async {
    final newName = _categoryControllers[category.id]!.text.trim();
    if (newName.isEmpty || newName == category.name) return;

    await HelpCategoryService.updateCategoryName(
      businessId: "courthouse_club_fitness",
      categoryId: category.id,
      newName: newName,
    );
    widget.onRefresh();
  }

  void _handleReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;

    final updated = List<HelpCategory>.from(widget.categories);
    final moved = updated.removeAt(oldIndex);
    updated.insert(newIndex, moved);

    await HelpCategoryService.updateCategoryOrder(
      businessId: "courthouse_club_fitness",
      orderedIds: updated.map((c) => c.id).toList(),
    );

    widget.onRefresh();
  }

  void _deleteCategory(HelpCategory category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Category'),
        content: const Text(
            'This will delete this category and its subcategories. Proceed?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;

    await HelpCategoryService.deleteCategory(
      businessId: "courthouse_club_fitness",
      categoryId: category.id,
    );
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 80),
      itemCount: widget.categories.length,
      onReorder: _handleReorder,
      buildDefaultDragHandles: false,
      itemBuilder: (context, index) {
        final category = widget.categories[index];
        return ReorderableDragStartListener(
          index: index,
          key: ValueKey('reorder_${category.id}'),
          child: _categoryTile(category),
        );
      },
    );
  }

  Widget _categoryTile(HelpCategory category) {
    final categoryArticles = widget.articles
        .where((a) => a.categoryId == category.id)
        .toList()
      ..sort((a, b) => a.categoryOrder.compareTo(b.categoryOrder));

    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: ValueKey(category.id),
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        childrenPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Row(
          children: [
            if (_isEditingCategory[category.id] == true)
              Expanded(
                child: TextField(
                  controller: _categoryControllers[category.id],
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    border: OutlineInputBorder(),
                  ),
                ),
              )
            else
              Expanded(
                child: Text(
                  category.name,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _isEditingCategory[category.id] == true
                  ? Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.check, color: Colors.green),
                          tooltip: "Save",
                          onPressed: () {
                            setState(
                                () => _isEditingCategory[category.id] = false);
                            _renameCategory(category);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          tooltip: "Cancel",
                          onPressed: () {
                            setState(() {
                              _isEditingCategory[category.id] = false;
                              _categoryControllers[category.id]?.text =
                                  category.name;
                            });
                          },
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, size: 20),
                          tooltip: "Rename Category",
                          onPressed: () {
                            setState(
                                () => _isEditingCategory[category.id] = true);
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          tooltip: "Delete Category",
                          onPressed: () => _deleteCategory(category),
                        ),
                      ],
                    ),
            ),
          ],
        ),
        children: [
          if (categoryArticles.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: Text("No articles in this category",
                  style: TextStyle(color: Colors.grey)),
            ),
          ...categoryArticles.map((article) {
            return ListTile(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6)),
              tileColor: Colors.grey[50],
              title: Text(article.title),
              trailing: IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                tooltip: "Delete Article",
                onPressed: () {
                  // 💡 In the next patch I'll wire this to the article delete properly
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text("Article delete not yet implemented")),
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}
