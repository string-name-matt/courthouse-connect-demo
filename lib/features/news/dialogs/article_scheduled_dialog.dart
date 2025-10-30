import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../../../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../models/article_model.dart';
import '../providers/article_provider.dart';
import '../utils/article_utils.dart';
import 'edit_article_dialog.dart';

class ArticleScheduledDialog extends ConsumerStatefulWidget {
  const ArticleScheduledDialog({Key? key}) : super(key: key);

  @override
  _ArticleScheduledDialogState createState() => _ArticleScheduledDialogState();
}

class _ArticleScheduledDialogState
    extends ConsumerState<ArticleScheduledDialog> {
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(userDataProvider);

    return userAsync.when(
      data: (user) {
        final scheduledArticlesAsync = user!.isAdmin
            ? ref.watch(scheduledArticlesProvider)
            : ref.watch(clubScheduledArticlesProvider(user.club));

        return _buildDialog(context, user, scheduledArticlesAsync);
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, stack) => Center(child: Text('Error loading user: $e')),
    );
  }

  Widget _buildDialog(BuildContext context, dynamic user,
      AsyncValue<List<Article>> scheduledArticlesAsync) {
    final bool mobile = isMobile(context);
    final double dialogMaxWidth =
        mobile ? MediaQuery.of(context).size.width - 32 : 700;
    final double dialogMaxHeight =
        mobile ? MediaQuery.of(context).size.height * 0.8 : 600;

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Scheduled Articles',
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
              const SizedBox(height: 8),
              const Divider(color: Colors.blueGrey),
              const SizedBox(height: 10),
              Expanded(
                child: scheduledArticlesAsync.when(
                  data: (articles) {
                    if (!user.isAdmin) {
                      final userClub = user.club?.toLowerCase().trim();
                      print('User Club: $userClub');
                      articles = articles.where((article) {
                        final club = article.club?.toLowerCase().trim();
                        return club != null &&
                            club.isNotEmpty &&
                            club == userClub;
                      }).toList();
                    }

                    if (articles.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.schedule,
                                size: mobile ? 48 : 64,
                                color: Colors.blueGrey[300]),
                            const SizedBox(height: 16),
                            Text(
                              'No scheduled articles.',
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
                        return _ArticleCard(
                          article: article,
                          mobile: mobile,
                          isDeleting: _isDeleting,
                          onDelete: () async {
                            final confirmed =
                                await _showDeleteConfirmation(context);
                            if (confirmed == true) {
                              setState(() => _isDeleting = true);
                              try {
                                await deleteArticle(context, ref, article);
                                // 👇 Invalidate the correct article provider
                                if (user?.isAdmin == true) {
                                  ref.invalidate(scheduledArticlesProvider);
                                } else {
                                  ref.invalidate(clubScheduledArticlesProvider(
                                      user?.club));
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Article deleted successfully!')),
                                );
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text('Error deleting article: $e')),
                                );
                              } finally {
                                setState(() => _isDeleting = false);
                              }
                            }
                          },
                          onEdit: () {
                            showDialog(
                              context: context,
                              builder: (context) =>
                                  EditArticleDialog(article: article),
                            ).then((_) {
                              ref.invalidate(scheduledArticlesProvider);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Article updated successfully!')),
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
              SizedBox(
                width: 150,
                child: ElevatedButton(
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
            'Are you sure you want to delete this scheduled article?'),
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
}

class _ArticleCard extends StatelessWidget {
  final Article article;
  final bool mobile;
  final bool isDeleting;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _ArticleCard({
    required this.article,
    required this.mobile,
    required this.isDeleting,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: EdgeInsets.symmetric(vertical: mobile ? 6 : 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(mobile ? 8 : 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
                borderRadius: BorderRadius.circular(mobile ? 8 : 10),
                child: CachedNetworkImage(
                  imageUrl:
                      (article.videoUrl != null && article.videoUrl!.isNotEmpty)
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
                    "Scheduled for: ${formatDate(article.startDateTime)}",
                    style: GoogleFonts.roboto(
                      fontSize: mobile ? 12 : 14,
                      color: Colors.blueGrey[600],
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(
                    Icons.edit,
                    color: Colors.orange[600],
                    size: mobile ? 20 : 24,
                  ),
                  tooltip: 'Edit Article',
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete,
                    color: isDeleting ? Colors.grey : Colors.red[600],
                    size: mobile ? 20 : 24,
                  ),
                  tooltip: 'Delete Article',
                  onPressed: isDeleting ? null : onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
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

String formatDate(DateTime? date) {
  if (date == null) return "No date set";
  return "${date.month}/${date.day}/${date.year} at ${date.hour}:${date.minute.toString().padLeft(2, '0')}";
}
