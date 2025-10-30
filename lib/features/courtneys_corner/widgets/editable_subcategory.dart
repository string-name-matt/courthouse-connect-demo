import 'package:flutter/material.dart';

import '../models/help_article_model.dart';
import 'editable_article_tile.dart';

class EditableSubcategory extends StatelessWidget {
  final String subcategoryName;
  final List<HelpArticle> articles;
  final bool isEditing;
  final TextEditingController controller;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(HelpArticle) onDeleteArticle;
  final void Function(HelpArticle) onSelectArticle;

  const EditableSubcategory({
    super.key,
    required this.subcategoryName,
    required this.articles,
    required this.isEditing,
    required this.controller,
    required this.onSave,
    required this.onCancel,
    required this.onEdit,
    required this.onDelete,
    required this.onDeleteArticle,
    required this.onSelectArticle,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Row(
          children: [
            Expanded(
              child: isEditing
                  ? TextField(
                      controller: controller,
                      autofocus: true,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                      onSubmitted: (_) => onSave(),
                    )
                  : Text(
                      subcategoryName,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.blueGrey[800],
                          ),
                    ),
            ),
            if (isEditing) ...[
              IconButton(
                icon: const Icon(Icons.check, color: Colors.green, size: 18),
                tooltip: "Save Subcategory",
                onPressed: onSave,
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.grey, size: 18),
                tooltip: "Cancel",
                onPressed: onCancel,
              ),
            ] else ...[
              IconButton(
                icon: const Icon(Icons.edit, size: 18),
                tooltip: "Edit Subcategory",
                onPressed: onEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red, size: 18),
                tooltip: "Delete Subcategory",
                onPressed: onDelete,
              ),
            ],
          ],
        ),
        children: articles.map((article) {
          return EditableArticleTile(
            article: article,
            onDelete: () => onDeleteArticle(article),
            onTap: () => onSelectArticle(article),
          );
        }).toList(),
      ),
    );
  }
}
