import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';
import '../models/help_article_model.dart';
import '../models/help_category_model.dart';
import '../providers/bulk_edit_provider.dart';
import '../providers/help_article_provider.dart';
import '../providers/help_category_provider.dart';

class HelpArticlesSidebar extends ConsumerWidget {
  const HelpArticlesSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _buildSidebar(context, ref);
  }

  Widget _buildSidebar(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(helpCategoriesStreamProvider);
    final articles =
        ref.watch(helpArticlesCachedProvider); // Use cached provider
    final isAdmin = ref.watch(isAdminProvider);
    final selectedArticleId = ref.watch(selectedArticleProvider);
    final bulkEditState = ref.watch(bulkEditProvider);

    final ScrollController sidebarScroll = ScrollController();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        border: const Border(
          right: BorderSide(color: Color(0xFFE0E0E0)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          // Bulk edit header
          if (bulkEditState.isEnabled)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFE0E0E0)),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.checklist,
                    color: Theme.of(context).primaryColor,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Select articles to edit',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (bulkEditState.hasSelectedArticles)
                    TextButton(
                      onPressed: () =>
                          ref.read(bulkEditProvider.notifier).clearSelection(),
                      child: const Text('Clear All'),
                    ),
                ],
              ),
            ),

          // Articles list
          Expanded(
            child: _buildContent(context, ref, categories, articles, isAdmin,
                selectedArticleId, bulkEditState, sidebarScroll),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<HelpCategory>> categories,
    AsyncValue<List<HelpArticle>> articles,
    bool isAdmin,
    String? selectedArticleId,
    BulkEditState bulkEditState,
    ScrollController sidebarScroll,
  ) {
    // Show skeleton while either is loading
    if (categories.isLoading || articles.isLoading) {
      return _buildSidebarSkeleton();
    }

    // Handle errors
    if (categories.hasError || articles.hasError) {
      return const Center(
        child: Text(
          "Failed to load articles",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    final catData = categories.asData?.value ?? [];
    final articleData = articles.asData?.value ?? [];

    return _buildArticlesList(context, ref, catData, articleData, isAdmin,
        selectedArticleId, bulkEditState, sidebarScroll);
  }

  Widget _buildSidebarSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 3,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 16,
              width: 120,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 12,
              width: 80,
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArticlesList(
    BuildContext context,
    WidgetRef ref,
    List<HelpCategory> catData,
    List<HelpArticle> articleData,
    bool isAdmin,
    String? selectedArticleId,
    BulkEditState bulkEditState,
    ScrollController sidebarScroll,
  ) {
    final now = DateTime.now();
    final filteredArticles = articleData.where((a) {
      if (!isAdmin) {
        final exp = a.expirationDate;
        if (exp != null && exp.isBefore(now)) {
          return false;
        }
      }
      return true;
    }).toList();

    if (catData.isEmpty) {
      return const Center(
        child: Text(
          "No categories found",
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return Scrollbar(
      controller: sidebarScroll,
      thumbVisibility: true,
      radius: const Radius.circular(8),
      child: ListView(
        controller: sidebarScroll,
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        children: catData
            .map((category) {
              final categoryArticles = filteredArticles
                  .where((a) => a.categoryId == category.id)
                  .toList();

              // Don't display category if it has no articles
              if (categoryArticles.isEmpty) {
                return null;
              }

              final subcategories = categoryArticles
                  .where((a) => a.subcategoryId?.isNotEmpty ?? false)
                  .map((a) => a.subcategoryId!)
                  .toSet()
                  .toList()
                ..sort();

              final topLevelArticles = categoryArticles
                  .where((a) => a.subcategoryId == null)
                  .toList();

              return _buildCategorySection(
                context,
                ref,
                category.name,
                topLevelArticles,
                subcategories,
                categoryArticles,
                selectedArticleId,
                bulkEditState,
              );
            })
            .whereType<Widget>() // Filter out null values
            .toList(),
      ),
    );
  }

  Widget _buildCategorySection(
    BuildContext context,
    WidgetRef ref,
    String categoryName,
    List<HelpArticle> topLevelArticles,
    List<String> subcategories,
    List<HelpArticle> categoryArticles,
    String? selectedArticleId,
    BulkEditState bulkEditState,
  ) {
    return ExpansionTile(
      leading: const Icon(Icons.folder, color: Colors.blueGrey),
      title: Text(
        categoryName,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
      tilePadding: const EdgeInsets.symmetric(horizontal: 4),
      childrenPadding: const EdgeInsets.only(left: 8, bottom: 8),
      children: [
        ...topLevelArticles.map(
          (article) => _buildArticleTile(
            context,
            ref,
            article,
            selectedArticleId,
            bulkEditState,
          ),
        ),
        ...subcategories
            .map((subId) {
              final subArticles = categoryArticles
                  .where((a) => a.subcategoryId == subId)
                  .toList();

              // Don't display subcategory if it has no articles
              if (subArticles.isEmpty) {
                return null;
              }

              final subSubcategories = subArticles
                  .where((a) => a.subSubcategoryId?.isNotEmpty ?? false)
                  .map((a) => a.subSubcategoryId!)
                  .toSet()
                  .toList()
                ..sort();

              final subTopArticles =
                  subArticles.where((a) => a.subSubcategoryId == null).toList();

              return _buildSubcategorySection(
                context,
                ref,
                subId,
                subTopArticles,
                subSubcategories,
                subArticles,
                selectedArticleId,
                bulkEditState,
              );
            })
            .whereType<Widget>(),
      ],
    );
  }

  Widget _buildSubcategorySection(
    BuildContext context,
    WidgetRef ref,
    String subcategoryId,
    List<HelpArticle> subTopArticles,
    List<String> subSubcategories,
    List<HelpArticle> subArticles,
    String? selectedArticleId,
    BulkEditState bulkEditState,
  ) {
    return ExpansionTile(
      leading: const Icon(Icons.folder_open, size: 20, color: Colors.blueGrey),
      title: Text(
        subcategoryId,
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
      ),
      tilePadding: const EdgeInsets.symmetric(horizontal: 8),
      childrenPadding: const EdgeInsets.only(left: 8, bottom: 4),
      children: [
        ...subTopArticles.map(
          (article) => _buildArticleTile(
            context,
            ref,
            article,
            selectedArticleId,
            bulkEditState,
          ),
        ),
        ...subSubcategories
            .map((subSubId) {
              final subSubArticles = subArticles
                  .where((a) => a.subSubcategoryId == subSubId)
                  .toList();

              // Don't display sub-subcategory if it has no articles
              if (subSubArticles.isEmpty) {
                return null;
              }

              return _buildSubSubcategorySection(
                context,
                ref,
                subSubId,
                subSubArticles,
                selectedArticleId,
                bulkEditState,
              );
            })
            .whereType<Widget>(),
      ],
    );
  }

  Widget _buildSubSubcategorySection(
    BuildContext context,
    WidgetRef ref,
    String subSubcategoryId,
    List<HelpArticle> subSubArticles,
    String? selectedArticleId,
    BulkEditState bulkEditState,
  ) {
    return ExpansionTile(
      leading: const Icon(Icons.subdirectory_arrow_right,
          size: 18, color: Colors.blueGrey),
      title: Text(
        subSubcategoryId,
        style: const TextStyle(fontWeight: FontWeight.w400, fontSize: 12),
      ),
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.only(left: 8, bottom: 4),
      children: subSubArticles
          .map((article) => _buildArticleTile(
                context,
                ref,
                article,
                selectedArticleId,
                bulkEditState,
              ))
          .toList(),
    );
  }

  Widget _buildArticleTile(
    BuildContext context,
    WidgetRef ref,
    HelpArticle article,
    String? selectedArticleId,
    BulkEditState bulkEditState,
  ) {
    final isAdmin = ref.watch(isAdminProvider);
    final isExpired = article.expirationDate != null &&
        article.expirationDate!.isBefore(DateTime.now());
    final isSelected = article.id == selectedArticleId;
    final isBulkSelected =
        bulkEditState.selectedArticleIds.contains(article.id);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      selected: isSelected && !bulkEditState.isEnabled,
      selectedTileColor: Colors.blueGrey.withOpacity(0.1),
      tileColor: isBulkSelected
          ? Theme.of(context).primaryColor.withOpacity(0.1)
          : null,
      leading: bulkEditState.isEnabled
          ? Checkbox(
              value: isBulkSelected,
              onChanged: (value) {
                ref
                    .read(bulkEditProvider.notifier)
                    .toggleArticleSelection(article.id);
              },
            )
          : Icon(
              isExpired && isAdmin ? Icons.history : Icons.insert_drive_file,
              size: 18,
              color: isExpired && isAdmin ? Colors.orange : Colors.blueGrey,
            ),
      title: Text(
        article.title,
        style: TextStyle(
          fontWeight: isSelected && !bulkEditState.isEnabled
              ? FontWeight.bold
              : FontWeight.normal,
          fontSize: 13,
          color: isExpired && isAdmin ? Colors.grey : null,
          fontStyle: isExpired && isAdmin ? FontStyle.italic : FontStyle.normal,
        ),
      ),
      onTap: bulkEditState.isEnabled
          ? () {
              ref
                  .read(bulkEditProvider.notifier)
                  .toggleArticleSelection(article.id);
            }
          : () async {
              await addToViewedArticles(article.id);
              ref.invalidate(viewedArticlesProvider);
              ref
                  .read(selectedArticleProvider.notifier)
                  .selectArticle(article.id);
            },
    );
  }
}
