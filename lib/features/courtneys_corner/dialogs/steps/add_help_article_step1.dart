import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../utils/utils.dart';
import '../components/add_help_article_inputs.dart';
import '../components/add_help_article_selectors.dart';

class AddHelpArticleStep1 extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController descriptionController;
  final TextEditingController newCategoryController;
  final TextEditingController newSubcategoryController;
  final List<String> keywords;
  final List<String> selectedKeywords;
  final List<String> jobTitles;
  final List<String> selectedJobTitles;
  final String? selectedCategory;
  final String? selectedSubcategory;
  final bool isAddingNewCategory;
  final bool isAddingNewSubcategory;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<String?> onSubcategoryChanged;
  final ValueChanged<String> onAddKeyword;
  final ValueChanged<String> onRemoveKeyword;
  final ValueChanged<String> onAddJobTitle;
  final ValueChanged<String> onRemoveJobTitle;
  final VoidCallback onToggleAddNewCategory;
  final VoidCallback onToggleAddNewSubcategory;
  final DateTime? expirationDate;
  final ValueChanged<DateTime?> onExpirationDateChanged;
  final List<Map<String, String>> attachments;
  final VoidCallback onAddAttachment;
  final ValueChanged<Map<String, String>> onRemoveAttachment;

  const AddHelpArticleStep1({
    super.key,
    required this.titleController,
    required this.descriptionController,
    required this.newCategoryController,
    required this.newSubcategoryController,
    required this.keywords,
    required this.selectedKeywords,
    required this.jobTitles,
    required this.selectedJobTitles,
    required this.selectedCategory,
    required this.selectedSubcategory,
    required this.isAddingNewCategory,
    required this.isAddingNewSubcategory,
    required this.onCategoryChanged,
    required this.onSubcategoryChanged,
    required this.onAddKeyword,
    required this.onRemoveKeyword,
    required this.onAddJobTitle,
    required this.onRemoveJobTitle,
    required this.onToggleAddNewCategory,
    required this.onToggleAddNewSubcategory,
    required this.expirationDate,
    required this.onExpirationDateChanged,
    required this.attachments,
    required this.onAddAttachment,
    required this.onRemoveAttachment,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile(context) ? 20 : 40,
          vertical: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Article Details",
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    )),
            const SizedBox(height: 20),
            AddHelpArticleTextField(
                controller: titleController, label: "Title"),
            const SizedBox(height: 16),
            AddHelpArticleTextField(
                controller: descriptionController, label: "Description"),
            const SizedBox(height: 16),
            CategorySelector(
              isAddingNew: isAddingNewCategory,
              selected: selectedCategory,
              newCategoryController: newCategoryController,
              onToggleAddNew: onToggleAddNewCategory,
              onChanged: onCategoryChanged,
            ),
            const SizedBox(height: 16),
            SubcategorySelector(
              isAddingNew: isAddingNewSubcategory,
              selected: selectedSubcategory,
              newSubcategoryController: newSubcategoryController,
              onToggleAddNew: onToggleAddNewSubcategory,
              onChanged: onSubcategoryChanged,
            ),
            const SizedBox(height: 16),
            KeywordSelector(
              keywords: keywords,
              selected: selectedKeywords,
              onAdd: onAddKeyword,
              onRemove: onRemoveKeyword,
            ),
            const SizedBox(height: 16),
            JobTitleSelector(
              jobTitles: jobTitles,
              selected: selectedJobTitles,
              onAdd: onAddJobTitle,
              onRemove: onRemoveJobTitle,
            ),
            const SizedBox(height: 24),
            Text("Expiration Date (Optional)",
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    expirationDate == null
                        ? "No expiration set"
                        : DateFormat.yMMMd().format(expirationDate!),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: expirationDate ?? DateTime.now(),
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 365)),
                      lastDate:
                          DateTime.now().add(const Duration(days: 365 * 5)),
                    );
                    if (picked != null) {
                      onExpirationDateChanged(picked);
                    }
                  },
                  child: const Text("Choose"),
                ),
                if (expirationDate != null)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: "Clear date",
                    onPressed: () => onExpirationDateChanged(null),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              "Attachments",
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: attachments
                  .map(
                    (att) => Chip(
                      label: Text(att['name'] ?? 'file'),
                      onDeleted: () => onRemoveAttachment(att),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: onAddAttachment,
              icon: const Icon(Icons.attach_file),
              label: const Text('Add Attachment'),
            ),
          ],
        ),
      ),
    );
  }
}
