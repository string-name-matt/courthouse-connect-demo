// quick_edit_article_dialog.dart
import 'package:flutter/material.dart';

import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import '../services/help_article_service.dart';

/// Quick edit dialog for changing article metadata without full editor
class QuickEditArticleDialog extends StatefulWidget {
  final HelpArticle article;
  final List<HelpCategory> categories;

  const QuickEditArticleDialog({
    super.key,
    required this.article,
    required this.categories,
  });

  @override
  State<QuickEditArticleDialog> createState() => _QuickEditArticleDialogState();
}

class _QuickEditArticleDialogState extends State<QuickEditArticleDialog> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _subcategoryController;
  late String? _selectedCategoryId;
  late bool _isHidden;
  DateTime? _expirationDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.article.title);
    _descriptionController =
        TextEditingController(text: widget.article.description);
    _subcategoryController =
        TextEditingController(text: widget.article.subcategoryId ?? '');
    _selectedCategoryId = widget.article.categoryId;
    _isHidden = widget.article.isHidden;
    _expirationDate = widget.article.expirationDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _subcategoryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Icon(Icons.edit, color: Colors.blue),
                  const SizedBox(width: 12),
                  const Text(
                    'Quick Edit Article',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const Divider(height: 32),

              // Form fields
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      TextField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Title',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.title),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Description
                      TextField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Description',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description),
                          alignLabelWithHint: true,
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Category
                      DropdownButtonFormField<String>(
                        value: _selectedCategoryId,
                        decoration: const InputDecoration(
                          labelText: 'Category',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.folder),
                        ),
                        items: widget.categories
                            .map((cat) => DropdownMenuItem(
                                  value: cat.id,
                                  child: Text(cat.name),
                                ))
                            .toList(),
                        onChanged: (value) {
                          setState(() => _selectedCategoryId = value);
                        },
                      ),

                      const SizedBox(height: 16),

                      // Subcategory
                      TextField(
                        controller: _subcategoryController,
                        decoration: const InputDecoration(
                          labelText: 'Subcategory (optional)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.folder_open),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Visibility toggle
                      SwitchListTile(
                        title: const Text('Hidden'),
                        subtitle: const Text(
                            'Hide this article from regular users'),
                        value: _isHidden,
                        onChanged: (value) {
                          setState(() => _isHidden = value);
                        },
                        secondary: const Icon(Icons.visibility_off),
                      ),

                      const SizedBox(height: 8),

                      // Expiration date
                      ListTile(
                        leading: const Icon(Icons.event),
                        title: const Text('Expiration Date'),
                        subtitle: Text(
                          _expirationDate != null
                              ? '${_expirationDate!.month}/${_expirationDate!.day}/${_expirationDate!.year}'
                              : 'No expiration',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_expirationDate != null)
                              IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  setState(() => _expirationDate = null);
                                },
                              ),
                            IconButton(
                              icon: const Icon(Icons.calendar_today),
                              onPressed: _selectExpirationDate,
                            ),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isSaving ? null : _saveChanges,
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save Changes'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _selectExpirationDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _expirationDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() => _expirationDate = date);
    }
  }

  Future<void> _saveChanges() async {
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title cannot be empty')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      await HelpArticleService.updateArticle(
        businessId: 'courthouse_club_fitness',
        articleId: widget.article.id,
        updates: {
          'title': _titleController.text.trim(),
          'description': _descriptionController.text.trim(),
          'categoryId': _selectedCategoryId,
          'subcategoryId': _subcategoryController.text.trim().isNotEmpty
              ? _subcategoryController.text.trim()
              : null,
          'isHidden': _isHidden,
          'expirationDate': _expirationDate,
        },
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Article updated successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating article: $e')),
        );
      }
    }
  }
}
