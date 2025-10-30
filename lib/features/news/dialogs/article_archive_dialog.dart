import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../models/article_model.dart';
import '../providers/article_provider.dart';
import '../utils/article_utils.dart';
import 'edit_article_dialog.dart';

class ArticleArchiveDialog extends ConsumerWidget {
  const ArticleArchiveDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userDataProvider).asData?.value;
    final archivedArticlesAsync = user?.isAdmin == true
        ? ref.watch(expiredArticlesProvider)
        : ref.watch(clubArchivedArticlesProvider(user?.club));

    final bool mobile = isMobile(context);
    final bool tablet = isTablet(context);

    final double dialogMaxWidth =
        mobile ? MediaQuery.of(context).size.width - 32 : 700;
    final double dialogMaxHeight =
        mobile ? MediaQuery.of(context).size.height * 0.8 : 700;
    final selected = ref.watch(selectedArchivedArticlesProvider);
    final selectedNotifier =
        ref.read(selectedArchivedArticlesProvider.notifier);
    final batchMode = ref.watch(batchDeleteModeProvider);
    final batchModeNotifier = ref.read(batchDeleteModeProvider.notifier);
    final allArticles = archivedArticlesAsync.value ?? [];

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: mobile ? 16 : 32,
        vertical: mobile ? 16 : 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(mobile ? 16 : 20),
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        constraints: BoxConstraints(
          maxWidth: dialogMaxWidth,
          maxHeight: dialogMaxHeight,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blueGrey[50]!, Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(mobile ? 16 : 20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 5,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(mobile ? 16 : 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Archived Articles',
                    style: GoogleFonts.roboto(
                      fontSize: mobile ? 20 : 24,
                      fontWeight: FontWeight.w900,
                      color: Colors.blueGrey[900],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close,
                        size: mobile ? 20 : 24, color: Colors.blueGrey),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Archived articles will be automatically deleted after 30 days',
                style: GoogleFonts.roboto(
                  fontSize: mobile ? 11 : 13,
                  color: Colors.blueGrey[500],
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 8),
              const Divider(color: Colors.blueGrey),
              const SizedBox(height: 10),

              // Content
              Expanded(
                child: archivedArticlesAsync.when(
                  data: (articles) {
                    // Filter out non-club articles for club directors
                    if (!(user?.isAdmin ?? false)) {
                      articles = articles
                          .where((article) => article.club == user?.club)
                          .toList();
                    }
                    if (articles.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.archive,
                              size: mobile ? 48 : 64,
                              color: Colors.blueGrey[300],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No expired articles found.',
                              style: GoogleFonts.roboto(
                                fontSize: mobile ? 14 : 16,
                                color: Colors.blueGrey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      itemCount: articles.length,
                      itemBuilder: (context, index) {
                        final article = articles[index];
                        final selectedArticles =
                            ref.watch(selectedArchivedArticlesProvider);
                        final showCheckbox = ref.watch(batchDeleteModeProvider);
                        final isSelected =
                            selectedArticles.contains(article.id);

                        return _ArticleCard(
                          article: article,
                          mobile: mobile,
                          selected: isSelected,
                          showCheckbox: showCheckbox,
                          onSelectedToggle: (articleId) {
                            final notifier = ref.read(
                                selectedArchivedArticlesProvider.notifier);
                            if (isSelected) {
                              notifier.update((state) {
                                final updated = {...state};
                                if (updated.contains(articleId)) {
                                  updated.remove(articleId);
                                } else {
                                  updated.add(articleId);
                                }
                                return updated;
                              });
                            } else {
                              notifier.update((state) => {...state, articleId});
                            }
                          },
                          onDelete: () async {
                            final confirmed =
                                await _showDeleteConfirmation(context);
                            if (confirmed == true) {
                              await deleteArticle(context, ref, article);
                            }
                          },
                          onRepost: () {
                            showDialog(
                              context: context,
                              builder: (context) =>
                                  EditArticleDialog(article: article),
                            ).then((_) {
                              ref.invalidate(expiredArticlesProvider);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Article reposted successfully!')),
                              );
                            });
                          },
                        );
                      },
                    );
                  },
                  loading: () => _ShimmerLoadingList(mobile: mobile),
                  error: (error, stack) => Center(
                    child: Text(
                      'Error: $error',
                      style: GoogleFonts.roboto(
                        fontSize: mobile ? 14 : 16,
                        color: Colors.red[700],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Footer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (allArticles.isNotEmpty)
                    Row(
                      children: [
                        // Toggle batch mode
                        OutlinedButton.icon(
                          icon:
                              Icon(batchMode ? Icons.cancel : Icons.select_all),
                          label: Text(batchMode
                              ? 'Cancel Selection'
                              : 'Select Articles'),
                          onPressed: () {
                            if (batchMode) {
                              // Exit selection mode
                              selectedNotifier.state = {};
                            }
                            batchModeNotifier.state = !batchMode;
                          },
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: Colors.blueGrey[400]!),
                            padding: EdgeInsets.symmetric(
                              horizontal: mobile ? 12 : 16,
                              vertical: mobile ? 8 : 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Delete Selected button (only if something selected)
                        if (batchMode && selected.isNotEmpty)
                          OutlinedButton.icon(
                            icon: const Icon(Icons.delete_forever),
                            label: Text('Delete Selected (${selected.length})'),
                            onPressed: () async {
                              final confirmed =
                                  await _showClearAllConfirmation(context);
                              if (confirmed == true) {
                                final toDelete = allArticles
                                    .where((a) => selected.contains(a.id))
                                    .toList();

                                for (final article in toDelete) {
                                  await deleteArticle(context, ref, article);
                                }

                                selectedNotifier.state = {};
                                batchModeNotifier.state = false;
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: Colors.red[400]!),
                              padding: EdgeInsets.symmetric(
                                horizontal: mobile ? 12 : 16,
                                vertical: mobile ? 8 : 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                      ],
                    )
                  else
                    const Spacer(),
                  // Close button
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey[800],
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: mobile ? 16 : 20,
                        vertical: mobile ? 10 : 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 4,
                    ),
                    child: Text(
                      'Close',
                      style: GoogleFonts.roboto(
                        fontSize: mobile ? 14 : 16,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _showDeleteConfirmation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Article',
          style: GoogleFonts.roboto(fontWeight: FontWeight.w700),
        ),
        content: const Text(
            'Are you sure you want to permanently delete this article?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showClearAllConfirmation(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Clear All Articles',
          style: GoogleFonts.roboto(fontWeight: FontWeight.w700),
        ),
        content: const Text(
            'Are you sure you want to permanently delete all archived articles?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );
  }
}

class _ArticleCard extends ConsumerWidget {
  final Article article;
  final bool mobile;
  final bool selected;
  final bool showCheckbox;
  final VoidCallback onDelete;
  final VoidCallback onRepost;
  final void Function(String articleId) onSelectedToggle;

  const _ArticleCard({
    required this.article,
    required this.mobile,
    required this.selected,
    required this.showCheckbox,
    required this.onDelete,
    required this.onRepost,
    required this.onSelectedToggle,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final description = _getPlainTextFromQuill(article.description);

    return GestureDetector(
      onTap: () {
        if (showCheckbox) {
          onSelectedToggle(article.id);
        }
      },
      child: Card(
        elevation: 4,
        margin: EdgeInsets.symmetric(vertical: mobile ? 6 : 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: EdgeInsets.all(mobile ? 8 : 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Optional Checkbox
              if (showCheckbox)
                Padding(
                  padding: const EdgeInsets.only(right: 8.0, top: 6.0),
                  child: Checkbox(
                    value: selected,
                    onChanged: (_) => onSelectedToggle(article.id),
                  ),
                ),
              // Thumbnail
              ClipRRect(
                  borderRadius: BorderRadius.circular(mobile ? 8 : 10),
                  child: CachedNetworkImage(
                    imageUrl: (article.videoUrl != null &&
                            article.videoUrl!.isNotEmpty)
                        ? (article.thumbnailUrl ?? '')
                        : (article.imageUrl ?? ''),
                    width: mobile ? 50 : 60,
                    height: mobile ? 50 : 60,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      width: mobile ? 50 : 60,
                      height: mobile ? 50 : 60,
                      color: Colors.grey[300],
                    ),
                    errorWidget: (context, url, error) => Icon(
                      Icons.broken_image,
                      size: mobile ? 50 : 60,
                      color: Colors.grey,
                    ),
                  )),
              const SizedBox(width: 12),
              // Title and Description
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      style: GoogleFonts.roboto(
                        fontSize: mobile ? 14 : 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                    if (article.club != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        "Club: ${article.club}",
                        style: GoogleFonts.roboto(
                          fontSize: mobile ? 11 : 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.blueGrey[400],
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      description.length > 50
                          ? "${description.substring(0, 50)}..."
                          : description,
                      style: GoogleFonts.roboto(
                        fontSize: mobile ? 12 : 14,
                        color: Colors.blueGrey[600],
                      ),
                    ),
                  ],
                ),
              ),
              // Actions
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.delete,
                      color: Colors.red[600],
                      size: mobile ? 20 : 24,
                    ),
                    tooltip: 'Delete Permanently',
                    onPressed: onDelete,
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.refresh,
                      color: Colors.blueGrey[600],
                      size: mobile ? 20 : 24,
                    ),
                    tooltip: 'Edit and Repost',
                    onPressed: onRepost,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getPlainTextFromQuill(String quillJson) {
    if (quillJson.isEmpty) return '';
    try {
      final decoded = jsonDecode(quillJson);
      final document = quill.Document.fromJson(decoded);
      return document.toPlainText();
    } catch (e) {
      return quillJson;
    }
  }
}

class _ShimmerLoadingList extends StatelessWidget {
  final bool mobile;

  const _ShimmerLoadingList({required this.mobile});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Padding(
          padding: EdgeInsets.symmetric(vertical: mobile ? 6 : 8),
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Card(
              elevation: 4,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: EdgeInsets.all(mobile ? 8 : 12),
                child: Row(
                  children: [
                    Container(
                      width: mobile ? 50 : 60,
                      height: mobile ? 50 : 60,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(mobile ? 8 : 10),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: mobile ? 12 : 14,
                            width: double.infinity,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: mobile ? 10 : 12,
                            width: mobile ? 100 : 150,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
