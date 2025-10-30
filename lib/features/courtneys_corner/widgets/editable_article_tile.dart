import 'package:flutter/material.dart';

import '../models/help_article_model.dart';

class EditableArticleTile extends StatelessWidget {
  final HelpArticle article;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const EditableArticleTile({
    super.key,
    required this.article,
    required this.onDelete,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      color: Colors.grey[50],
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        tileColor: Colors.grey[50],
        title: Text(
          article.title,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
        ),
        subtitle: article.description.isNotEmpty
            ? Text(
                article.description,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: Colors.grey[600]),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              )
            : null,
        onTap: onTap,
        trailing: IconButton(
          icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
          tooltip: "Delete Article",
          onPressed: onDelete,
        ),
      ),
    );
  }
}
