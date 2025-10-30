import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/help_category_model.dart';
import '../providers/bulk_edit_provider.dart';
import '../providers/help_article_provider.dart';
import '../providers/help_category_provider.dart';
import '../services/bulk_edit_service.dart';
import '../controllers/article_form_controller.dart';

class BulkActionBar extends ConsumerStatefulWidget {
  const BulkActionBar({super.key});

  @override
  ConsumerState<BulkActionBar> createState() => _BulkActionBarState();
}

class _BulkActionBarState extends ConsumerState<BulkActionBar> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    final bulkEditState = ref.watch(bulkEditProvider);
    
    if (!bulkEditState.isEnabled || !bulkEditState.hasSelectedArticles) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).primaryColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Selection counter
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${bulkEditState.selectedCount} article${bulkEditState.selectedCount == 1 ? '' : 's'} selected',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            // Action buttons - centered to avoid chat button
            if (_isProcessing)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildActionButton(
                    icon: Icons.folder_open,
                    label: 'Move',
                    onPressed: _showMoveDialog,
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    icon: Icons.people,
                    label: 'Restrictions',
                    onPressed: _showJobTitleDialog,
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    icon: Icons.schedule,
                    label: 'Expiry',
                    onPressed: _showExpirationDialog,
                  ),
                  const SizedBox(width: 8),
                  _buildActionButton(
                    icon: Icons.delete,
                    label: 'Delete',
                    onPressed: _showDeleteDialog,
                    isDestructive: true,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    bool isDestructive = false,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: isDestructive ? Colors.red : Colors.white,
        foregroundColor: isDestructive ? Colors.white : Theme.of(context).primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        minimumSize: const Size(0, 36),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  void _showMoveDialog() async {
    final categories = ref.read(helpCategoriesStreamProvider).value ?? [];
    if (categories.isEmpty) {
      _showSnackBar('No categories available');
      return;
    }

    final result = await showDialog<Map<String, String?>>(
      context: context,
      builder: (context) => _MoveToCategoryDialog(categories: categories),
    );

    if (result != null && mounted) {
      await _moveArticles(result);
    }
  }

  void _showJobTitleDialog() async {
    final formController = ArticleFormController(context: context);
    await formController.fetchJobTitles();

    if (!mounted) return;

    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => _JobTitleRestrictionsDialog(
        availableJobTitles: formController.jobTitles,
      ),
    );

    if (result != null && mounted) {
      await _updateJobTitleRestrictions(result);
    }
  }

  void _showExpirationDialog() async {
    final result = await showDialog<DateTime?>(
      context: context,
      builder: (context) => const _ExpirationDateDialog(),
    );

    if (result != null && mounted) {
      await _setExpirationDate(result);
    }
  }

  void _showDeleteDialog() async {
    final bulkEditState = ref.read(bulkEditProvider);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Articles'),
        content: Text(
          'Are you sure you want to delete ${bulkEditState.selectedCount} article${bulkEditState.selectedCount == 1 ? '' : 's'}? This action cannot be undone.',
        ),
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

    if (confirm == true && mounted) {
      await _deleteArticles();
    }
  }

  Future<void> _moveArticles(Map<String, String?> destination) async {
    setState(() => _isProcessing = true);
    
    try {
      final bulkEditState = ref.read(bulkEditProvider);
      await BulkEditService.moveArticlesToCategory(
        articleIds: bulkEditState.selectedArticleIds.toList(),
        newCategoryId: destination['categoryId']!,
        newSubcategoryId: destination['subcategoryId'],
        newSubSubcategoryId: destination['subSubcategoryId'],
      );

      // Refresh data and exit bulk edit mode
      ref.invalidate(helpArticlesStreamProvider);
      ref.read(bulkEditProvider.notifier).exitBulkEditMode();
      _showSnackBar('Articles moved successfully');
    } catch (e) {
      _showSnackBar('Error moving articles: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _updateJobTitleRestrictions(List<String> jobTitles) async {
    setState(() => _isProcessing = true);
    
    try {
      final bulkEditState = ref.read(bulkEditProvider);
      await BulkEditService.updateJobTitleRestrictions(
        articleIds: bulkEditState.selectedArticleIds.toList(),
        jobTitles: jobTitles,
      );

      ref.invalidate(helpArticlesStreamProvider);
      ref.read(bulkEditProvider.notifier).exitBulkEditMode();
      _showSnackBar('Job title restrictions updated');
    } catch (e) {
      _showSnackBar('Error updating restrictions: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _setExpirationDate(DateTime expirationDate) async {
    setState(() => _isProcessing = true);
    
    try {
      final bulkEditState = ref.read(bulkEditProvider);
      await BulkEditService.setExpirationDate(
        articleIds: bulkEditState.selectedArticleIds.toList(),
        expirationDate: expirationDate,
      );

      ref.invalidate(helpArticlesStreamProvider);
      ref.read(bulkEditProvider.notifier).exitBulkEditMode();
      _showSnackBar('Expiration date set');
    } catch (e) {
      _showSnackBar('Error setting expiration: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _deleteArticles() async {
    setState(() => _isProcessing = true);
    
    try {
      final bulkEditState = ref.read(bulkEditProvider);
      await BulkEditService.deleteArticles(
        articleIds: bulkEditState.selectedArticleIds.toList(),
      );

      ref.invalidate(helpArticlesStreamProvider);
      ref.read(bulkEditProvider.notifier).exitBulkEditMode();
      _showSnackBar('Articles deleted successfully');
    } catch (e) {
      _showSnackBar('Error deleting articles: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

// Dialog for selecting move destination
class _MoveToCategoryDialog extends StatefulWidget {
  final List<HelpCategory> categories;

  const _MoveToCategoryDialog({required this.categories});

  @override
  State<_MoveToCategoryDialog> createState() => _MoveToCategoryDialogState();
}

class _MoveToCategoryDialogState extends State<_MoveToCategoryDialog> {
  String? selectedCategoryId;
  String? selectedSubcategoryId;
  String? selectedSubSubcategoryId;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Move Articles To'),
      content: SizedBox(
        width: 300,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: selectedCategoryId,
              decoration: const InputDecoration(
                labelText: 'Category',
                border: OutlineInputBorder(),
              ),
              items: widget.categories
                  .map((cat) => DropdownMenuItem(
                        value: cat.id,
                        child: Text(cat.name),
                      ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  selectedCategoryId = value;
                  selectedSubcategoryId = null;
                  selectedSubSubcategoryId = null;
                });
              },
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Subcategory (optional)',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => selectedSubcategoryId = value.trim().isEmpty ? null : value.trim(),
            ),
            const SizedBox(height: 12),
            TextField(
              decoration: const InputDecoration(
                labelText: 'Sub-subcategory (optional)',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => selectedSubSubcategoryId = value.trim().isEmpty ? null : value.trim(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: selectedCategoryId == null
              ? null
              : () => Navigator.pop(context, {
                    'categoryId': selectedCategoryId,
                    'subcategoryId': selectedSubcategoryId,
                    'subSubcategoryId': selectedSubSubcategoryId,
                  }),
          child: const Text('Move'),
        ),
      ],
    );
  }
}

// Dialog for job title restrictions
class _JobTitleRestrictionsDialog extends StatefulWidget {
  final List<String> availableJobTitles;

  const _JobTitleRestrictionsDialog({required this.availableJobTitles});

  @override
  State<_JobTitleRestrictionsDialog> createState() => _JobTitleRestrictionsDialogState();
}

class _JobTitleRestrictionsDialogState extends State<_JobTitleRestrictionsDialog> {
  final Set<String> selectedJobTitles = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set Job Title Restrictions'),
      content: SizedBox(
        width: 300,
        height: 400,
        child: Column(
          children: [
            CheckboxListTile(
              title: const Text('All Job Titles'),
              value: selectedJobTitles.contains('All'),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    selectedJobTitles.clear();
                    selectedJobTitles.add('All');
                  } else {
                    selectedJobTitles.remove('All');
                  }
                });
              },
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: widget.availableJobTitles
                    .where((title) => title != 'All')
                    .map((jobTitle) => CheckboxListTile(
                          title: Text(jobTitle),
                          value: selectedJobTitles.contains(jobTitle),
                          onChanged: selectedJobTitles.contains('All')
                              ? null
                              : (value) {
                                  setState(() {
                                    if (value == true) {
                                      selectedJobTitles.add(jobTitle);
                                    } else {
                                      selectedJobTitles.remove(jobTitle);
                                    }
                                  });
                                },
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, selectedJobTitles.toList()),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

// Dialog for expiration date
class _ExpirationDateDialog extends StatefulWidget {
  const _ExpirationDateDialog();

  @override
  State<_ExpirationDateDialog> createState() => _ExpirationDateDialogState();
}

class _ExpirationDateDialogState extends State<_ExpirationDateDialog> {
  DateTime? selectedDate;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Set Expiration Date'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(selectedDate == null 
                ? 'No date selected' 
                : DateFormat.yMMMd().format(selectedDate!)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: selectedDate ?? DateTime.now().add(const Duration(days: 30)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
              );
              if (date != null) {
                setState(() => selectedDate = date);
              }
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: selectedDate == null
              ? null
              : () => Navigator.pop(context, selectedDate),
          child: const Text('Set Date'),
        ),
      ],
    );
  }
}