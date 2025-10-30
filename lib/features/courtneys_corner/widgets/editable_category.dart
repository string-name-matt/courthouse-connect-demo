import 'package:flutter/material.dart';

import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import 'editable_article_tile.dart';
import 'editable_subcategory.dart';

class EditableCategory extends StatelessWidget {
  final HelpCategory category;
  final List<HelpArticle> articlesWithoutSubcategory;
  final Map<String, List<HelpArticle>> subcategories;
  final bool isEditing;
  final TextEditingController controller;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(String subcategoryId) onEditSubcategory;
  final void Function(String subcategoryId) onDeleteSubcategory;
  final void Function(String subcategoryId) onSaveSubcategory;
  final void Function(String subcategoryId) onCancelSubcategoryEdit;
  final Map<String, bool> isEditingSubcategory;
  final Map<String, TextEditingController> subcategoryControllers;
  final void Function(HelpArticle) onDeleteArticle;
  final void Function(HelpArticle) onSelectArticle;

  const EditableCategory({
    super.key,
    required this.category,
    required this.articlesWithoutSubcategory,
    required this.subcategories,
    required this.isEditing,
    required this.controller,
    required this.onSave,
    required this.onCancel,
    required this.onEdit,
    required this.onDelete,
    required this.onEditSubcategory,
    required this.onDeleteSubcategory,
    required this.onSaveSubcategory,
    required this.onCancelSubcategoryEdit,
    required this.isEditingSubcategory,
    required this.subcategoryControllers,
    required this.onDeleteArticle,
    required this.onSelectArticle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Row(
          children: [
            Expanded(
              child: isEditing
                  ? TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      onSubmitted: (_) => onSave(),
                    )
                  : Text(
                      category.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blueGrey[900],
                          ),
                    ),
            ),
            if (isEditing) ...[
              IconButton(
                icon: const Icon(Icons.check, color: Colors.green),
                tooltip: "Save Category",
                onPressed: onSave,
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                tooltip: "Cancel",
                onPressed: onCancel,
              ),
            ] else ...[
              IconButton(
                icon: const Icon(Icons.edit),
                tooltip: "Edit Category",
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                tooltip: "Delete Category",
                onPressed: onDelete,
              ),
            ],
          ],
        ),
        children: [
          // Articles without a subcategory
          if (articlesWithoutSubcategory.isNotEmpty)
            ...articlesWithoutSubcategory.map((article) => EditableArticleTile(
                  article: article,
                  onDelete: () => onDeleteArticle(article),
                  onTap: () => onSelectArticle(article),
                )),

          // Subcategories
          ...subcategories.entries.map((entry) {
            final subcategoryId = entry.key;
            final articles = entry.value;

            return EditableSubcategory(
              subcategoryName: subcategoryId,
              articles: articles,
              isEditing: isEditingSubcategory[subcategoryId] ?? false,
              controller: subcategoryControllers[subcategoryId]!,
              onEdit: () => onEditSubcategory(subcategoryId),
              onSave: () => onSaveSubcategory(subcategoryId),
              onCancel: () => onCancelSubcategoryEdit(subcategoryId),
              onDelete: () => onDeleteSubcategory(subcategoryId),
              onDeleteArticle: onDeleteArticle,
              onSelectArticle: onSelectArticle,
            );
          }),
        ],
      ),
    );
  }
}
