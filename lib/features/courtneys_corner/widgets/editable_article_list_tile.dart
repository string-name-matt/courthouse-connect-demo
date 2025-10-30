import 'package:flutter/material.dart';

import '../models/help_article_model.dart';

class ArticleListTile extends StatelessWidget {
  final HelpArticle article;
  final bool isAdmin;
  final bool isDragging;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const ArticleListTile({
    super.key,
    required this.article,
    this.isAdmin = false,
    this.isDragging = false,
    this.onEdit,
    this.onDelete,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      leading: Icon(Icons.article_outlined,
          color: isDragging ? Colors.grey : Colors.blueGrey[400]),
      title: Text(
        article.title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: isDragging ? Colors.grey : Colors.black87,
          fontSize: 14,
        ),
      ),
      subtitle: Text(
        article.description,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: isDragging ? Colors.grey : Colors.grey[600],
        ),
      ),
      trailing: isAdmin
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 18),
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
    );
  }
}
