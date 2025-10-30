import 'package:flutter/material.dart';

import '../models/help_article_model.dart';

class ArticleListTile extends StatelessWidget {
  final HelpArticle article;
  final bool isAdmin;
  final bool isDragging;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;
  final VoidCallback? onTap;

  const ArticleListTile({
    super.key,
    required this.article,
    required this.isAdmin,
    this.isDragging = false,
    this.onDelete,
    this.onEdit,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      tileColor: isDragging ? Colors.blueGrey[50] : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      leading:
          isAdmin ? const Icon(Icons.drag_handle, color: Colors.grey) : null,
      title: Text(
        article.title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      subtitle: article.description.isNotEmpty
          ? Text(
              article.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            )
          : null,
      trailing: isAdmin
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon:
                      const Icon(Icons.edit, size: 18, color: Colors.blueGrey),
                  tooltip: "Edit Article",
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                  tooltip: "Delete Article",
                  onPressed: onDelete,
                ),
              ],
            )
          : null,
      onTap: onTap,
    );
  }
}
