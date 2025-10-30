// lib/widgets/editable_subcategory_tile.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/help_article_model.dart';
import '../services/help_article_service.dart';
import 'editable_article_list_tile.dart';

class EditableSubcategoryTile extends ConsumerWidget {
  final String categoryId;
  final String subcategoryId;
  final List<HelpArticle> articles;
  final bool isAdmin;
  final VoidCallback onRefresh;

  const EditableSubcategoryTile({
    super.key,
    required this.categoryId,
    required this.subcategoryId,
    required this.articles,
    required this.isAdmin,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ExpansionTile(
      leading: const Icon(Icons.folder_open, size: 20, color: Colors.blueGrey),
      title: Text(
        subcategoryId,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
      trailing: isAdmin
          ? IconButton(
              icon: const Icon(Icons.delete, size: 18, color: Colors.red),
              tooltip: "Delete Subcategory (removes articles too)",
              onPressed: () => _confirmDeleteSubcategory(context),
            )
          : null,
      children: articles.map((article) {
        return ArticleListTile(
          article: article,
          isAdmin: isAdmin,
          onDelete: () => _deleteArticle(article),
        );
      }).toList(),
    );
  }

  void _confirmDeleteSubcategory(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Subcategory"),
        content: const Text(
            "Are you sure you'd like to delete this subcategory and all its articles?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteSubcategory();
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSubcategory() async {
    for (final article in articles) {
      await HelpArticleService.deleteArticle(
        businessId: "courthouse_club_fitness",
        articleId: article.id,
      );
    }
    onRefresh();
  }

  Future<void> _deleteArticle(HelpArticle article) async {
    await HelpArticleService.deleteArticle(
      businessId: "courthouse_club_fitness",
      articleId: article.id,
    );
    onRefresh();
  }
}
