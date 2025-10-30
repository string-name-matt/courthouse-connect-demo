// lib/widgets/editable_category_tile.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import '../services/help_category_service.dart';
import 'editable_article_list_tile.dart';
import 'editable_subcategory_tile.dart';

class EditableCategoryTile extends ConsumerStatefulWidget {
  final HelpCategory category;
  final List<HelpArticle> articles;
  final bool isAdmin;
  final VoidCallback onRefresh;

  const EditableCategoryTile({
    super.key,
    required this.category,
    required this.articles,
    required this.isAdmin,
    required this.onRefresh,
  });

  @override
  ConsumerState<EditableCategoryTile> createState() =>
      _EditableCategoryTileState();
}

class _EditableCategoryTileState extends ConsumerState<EditableCategoryTile> {
  bool isEditing = false;
  late TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.category.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categoryArticles = widget.articles
        .where((a) => a.subcategoryId == null || a.subcategoryId!.isEmpty)
        .toList();

    final subcategories = widget.articles
        .where((a) => a.subcategoryId != null && a.subcategoryId!.isNotEmpty)
        .map((a) => a.subcategoryId!)
        .toSet()
        .toList()
      ..sort();

    return Card(
      key: ValueKey(widget.category.id),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      child: ExpansionTile(
        leading: const Icon(Icons.folder, size: 24, color: Colors.blueGrey),
        title: isEditing
            ? TextField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onSubmitted: (_) => _saveCategoryName(),
              )
            : Text(
                widget.category.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
        trailing: widget.isAdmin
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isEditing)
                    IconButton(
                      icon: const Icon(Icons.check, color: Colors.green),
                      tooltip: "Save",
                      onPressed: _saveCategoryName,
                    )
                  else
                    IconButton(
                      icon: const Icon(Icons.edit, size: 20),
                      tooltip: "Rename Category",
                      onPressed: () => setState(() => isEditing = true),
                    ),
                ],
              )
            : null,
        children: [
          // Articles without subcategory
          ...categoryArticles.map((article) => ArticleListTile(
                article: article,
                isAdmin: widget.isAdmin,
                onDelete: () => widget.onRefresh(),
              )),

          // Subcategories
          ...subcategories.map((subId) {
            final subArticles =
                widget.articles.where((a) => a.subcategoryId == subId).toList();

            return EditableSubcategoryTile(
              key: ValueKey(subId),
              categoryId: widget.category.id,
              subcategoryId: subId,
              articles: subArticles,
              isAdmin: widget.isAdmin,
              onRefresh: widget.onRefresh,
            );
          })
        ],
      ),
    );
  }

  void _saveCategoryName() async {
    final newName = _nameController.text.trim();
    if (newName.isEmpty || newName == widget.category.name) {
      setState(() => isEditing = false);
      return;
    }

    await HelpCategoryService.updateCategoryName(
      businessId: "courthouse_club_fitness",
      categoryId: widget.category.id,
      newName: newName,
    );

    setState(() => isEditing = false);
    widget.onRefresh();
  }
}
