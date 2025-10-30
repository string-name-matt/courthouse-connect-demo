// article_management_card.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/help_article_model.dart';
import '../../models/help_category_model.dart';
import '../../services/help_article_service.dart';
import '../../dialogs/quick_edit_article_dialog.dart';

/// Individual article card with quick actions and metadata
class ArticleManagementCard extends StatelessWidget {
  final HelpArticle article;
  final HelpCategory category;
  final List<HelpCategory> categories;

  const ArticleManagementCard({
    super.key,
    required this.article,
    required this.category,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    final isExpired = article.expirationDate != null &&
        article.expirationDate!.isBefore(DateTime.now());

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _showQuickEdit(context),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title and status
              Row(
                children: [
                  Expanded(
                    child: Text(
                      article.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isExpired ? Colors.grey : Colors.black87,
                        decoration:
                            isExpired ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  if (isExpired)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.history, size: 14, color: Colors.orange),
                          const SizedBox(width: 4),
                          Text(
                            'Expired',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.orange.shade900,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (article.isHidden)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      margin: const EdgeInsets.only(left: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.visibility_off, size: 14),
                          SizedBox(width: 4),
                          Text(
                            'Hidden',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 8),

              // Description
              if (article.description.isNotEmpty)
                Text(
                  article.description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

              const SizedBox(height: 12),

              // Metadata row
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _buildMetadata(
                    icon: Icons.folder,
                    label: category.name,
                    color: Colors.blue,
                  ),
                  if (article.subcategoryId != null)
                    _buildMetadata(
                      icon: Icons.folder_open,
                      label: article.subcategoryId!,
                      color: Colors.orange,
                    ),
                  _buildMetadata(
                    icon: Icons.update,
                    label: _formatDate(article.updatedAt.toDate()),
                    color: Colors.grey,
                  ),
                  if (article.keywords.isNotEmpty)
                    _buildMetadata(
                      icon: Icons.label,
                      label: '${article.keywords.length} keywords',
                      color: Colors.green,
                    ),
                ],
              ),

              const SizedBox(height: 12),

              // Action buttons
              Row(
                children: [
                  _buildActionButton(
                    context,
                    icon: Icons.edit,
                    label: 'Quick Edit',
                    color: Colors.blue,
                    onPressed: () => _showQuickEdit(context),
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    context,
                    icon: Icons.drive_file_move,
                    label: 'Move',
                    color: Colors.orange,
                    onPressed: () => _showMoveDialog(context),
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    context,
                    icon: Icons.content_copy,
                    label: 'Duplicate',
                    color: Colors.green,
                    onPressed: () => _duplicateArticle(context),
                  ),
                  const Spacer(),
                  _buildActionButton(
                    context,
                    icon: Icons.delete,
                    label: 'Delete',
                    color: Colors.red,
                    onPressed: () => _confirmDelete(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMetadata({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade700,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onPressed,
  }) {
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      return 'Today ${DateFormat('h:mm a').format(date)}';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return DateFormat('MMM d, y').format(date);
    }
  }

  void _showQuickEdit(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => QuickEditArticleDialog(
        article: article,
        categories: categories,
      ),
    );
  }

  void _showMoveDialog(BuildContext context) {
    String? selectedCategoryId = article.categoryId;
    String? selectedSubcategoryId = article.subcategoryId;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Move Article'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: selectedCategoryId,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    border: OutlineInputBorder(),
                  ),
                  items: categories
                      .map((cat) => DropdownMenuItem(
                            value: cat.id,
                            child: Text(cat.name),
                          ))
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedCategoryId = value;
                      selectedSubcategoryId = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Subcategory (optional)',
                    border: OutlineInputBorder(),
                  ),
                  controller: TextEditingController(text: selectedSubcategoryId),
                  onChanged: (value) => selectedSubcategoryId = value.isNotEmpty ? value : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (selectedCategoryId != null) {
                  await _moveArticle(
                    context,
                    selectedCategoryId!,
                    selectedSubcategoryId,
                  );
                  if (context.mounted) Navigator.pop(context);
                }
              },
              child: const Text('Move'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _moveArticle(
    BuildContext context,
    String categoryId,
    String? subcategoryId,
  ) async {
    try {
      await HelpArticleService.updateArticle(
        businessId: 'courthouse_club_fitness',
        articleId: article.id,
        updates: {
          'categoryId': categoryId,
          'subcategoryId': subcategoryId,
          'subSubcategoryId': null,
        },
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article moved successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error moving article: $e')),
        );
      }
    }
  }

  Future<void> _duplicateArticle(BuildContext context) async {
    try {
      await HelpArticleService.duplicateArticle(
        businessId: 'courthouse_club_fitness',
        articleId: article.id,
      );

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article duplicated successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error duplicating article: $e')),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Article'),
        content: Text('Delete "${article.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        await HelpArticleService.deleteArticle(
          businessId: 'courthouse_club_fitness',
          articleId: article.id,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Article deleted')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting article: $e')),
          );
        }
      }
    }
  }
}
