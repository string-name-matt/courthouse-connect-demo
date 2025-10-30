// lib/screens/editable_organizer_screen.dart
import 'package:flutter/material.dart';

import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import '../widgets/editable_tree.dart';

class EditableOrganizerScreen extends StatelessWidget {
  final List<HelpCategory> categories;
  final List<HelpArticle> articles;
  final VoidCallback onRefresh;

  const EditableOrganizerScreen({
    super.key,
    required this.categories,
    required this.articles,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Organizer",
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey[900],
                      ),
                ),
                ElevatedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text("Refresh"),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
          const Divider(thickness: 1),

          // Organizer Tree
          Expanded(
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: EditableTree(
                  categories: categories,
                  articles: articles,
                  onRefresh: onRefresh,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
