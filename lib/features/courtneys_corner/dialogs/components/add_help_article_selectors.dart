import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/help_article_provider.dart';
import '../../providers/help_category_provider.dart';

class CategorySelector extends ConsumerWidget {
  final bool isAddingNew;
  final String? selected;
  final TextEditingController newCategoryController;
  final VoidCallback onToggleAddNew;
  final ValueChanged<String?> onChanged;

  const CategorySelector({
    super.key,
    required this.isAddingNew,
    required this.selected,
    required this.newCategoryController,
    required this.onToggleAddNew,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Category", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Consumer(
          builder: (context, ref, _) {
            final asyncCategories = ref.watch(helpCategoriesStreamProvider);
            return asyncCategories.when(
              data: (categories) => DropdownButtonFormField<String>(
                value: isAddingNew ? null : selected,
                decoration: _dropdownDecoration(),
                items: [
                  ...categories.map((c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(c.name),
                      )),
                  const DropdownMenuItem(
                      value: "ADD_NEW", child: Text("➕ Add New Category")),
                ],
                onChanged: (value) {
                  if (value == "ADD_NEW") {
                    onToggleAddNew();
                  } else {
                    onChanged(value);
                  }
                },
              ),
              loading: () => const LinearProgressIndicator(),
              error: (err, _) => Text("Error: $err"),
            );
          },
        ),
        if (isAddingNew)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextField(
              controller: newCategoryController,
              decoration: _inputDecoration("Enter New Category"),
            ),
          ),
      ],
    );
  }
}

class SubcategorySelector extends ConsumerWidget {
  final bool isAddingNew;
  final String? selected;
  final TextEditingController newSubcategoryController;
  final VoidCallback onToggleAddNew;
  final ValueChanged<String?> onChanged;

  const SubcategorySelector({
    super.key,
    required this.isAddingNew,
    required this.selected,
    required this.newSubcategoryController,
    required this.onToggleAddNew,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Subcategory (Optional)",
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Consumer(
          builder: (context, ref, _) {
            final asyncArticles = ref.watch(helpArticlesManagementProvider);
            return asyncArticles.when(
              data: (articles) {
                final subcategories = articles
                    .map((a) => a.subcategoryId)
                    .whereType<String>()
                    .toSet()
                    .toList()
                  ..sort();
                return DropdownButtonFormField<String>(
                  value: isAddingNew ? null : selected,
                  decoration: _dropdownDecoration(),
                  items: [
                    ...subcategories.map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s),
                        )),
                    const DropdownMenuItem(
                        value: "ADD_NEW", child: Text("➕ Add New Subcategory")),
                  ],
                  onChanged: (value) {
                    if (value == "ADD_NEW") {
                      onToggleAddNew();
                    } else {
                      onChanged(value);
                    }
                  },
                );
              },
              loading: () => const LinearProgressIndicator(),
              error: (err, _) => Text("Error: $err"),
            );
          },
        ),
        if (isAddingNew)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: TextField(
              controller: newSubcategoryController,
              decoration: _inputDecoration("Enter New Subcategory"),
            ),
          ),
      ],
    );
  }
}

class KeywordSelector extends StatelessWidget {
  final List<String> keywords;
  final List<String> selected;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  const KeywordSelector({
    super.key,
    required this.keywords,
    required this.selected,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Keywords", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: selected
              .map((k) => Chip(
                    label: Text(k),
                    deleteIcon: const Icon(Icons.close),
                    onDeleted: () => onRemove(k),
                  ))
              .toList(),
        ),
        const SizedBox(height: 6),
        Autocomplete<String>(
          optionsBuilder: (value) {
            if (value.text.isEmpty) return const Iterable<String>.empty();
            return keywords.where(
                (k) => k.toLowerCase().startsWith(value.text.toLowerCase()));
          },
          onSelected: (k) => onAdd(k),
          fieldViewBuilder: (context, controller, focusNode, _) {
            return TextField(
              controller: controller,
              focusNode: focusNode,
              decoration: _inputDecoration("Type or Select a Keyword").copyWith(
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    final keyword = controller.text.trim();
                    if (keyword.isNotEmpty && !selected.contains(keyword)) {
                      onAdd(keyword);
                      controller.clear();
                    }
                  },
                ),
              ),
              onSubmitted: (keyword) {
                if (keyword.isNotEmpty && !selected.contains(keyword)) {
                  onAdd(keyword);
                  controller.clear();
                }
              },
            );
          },
        ),
      ],
    );
  }
}

class JobTitleSelector extends StatelessWidget {
  final List<String> jobTitles;
  final List<String> selected;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  const JobTitleSelector({
    super.key,
    required this.jobTitles,
    required this.selected,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("Visible to Specific Employee Types",
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: selected
              .map((title) => Chip(
                    label: Text(title),
                    deleteIcon:
                        selected.length > 1 ? const Icon(Icons.close) : null,
                    onDeleted:
                        selected.length > 1 ? () => onRemove(title) : null,
                  ))
              .toList(),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          decoration: _dropdownDecoration(),
          items: [
            const DropdownMenuItem(value: "All", child: Text("All Employees")),
            ...jobTitles.map((t) => DropdownMenuItem(
                  value: t,
                  child: Text(t),
                )),
          ],
          onChanged: (value) {
            if (value == null) return;
            if (value == "All") {
              onAdd("All");
            } else if (!selected.contains(value)) {
              onAdd(value);
            }
          },
        ),
      ],
    );
  }
}

InputDecoration _inputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    filled: true,
    fillColor: Colors.grey[50],
    border: const OutlineInputBorder(),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  );
}

InputDecoration _dropdownDecoration() {
  return const InputDecoration(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(),
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
  );
}
