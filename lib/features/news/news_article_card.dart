import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:ch_connect/features/news/providers/article_provider.dart';
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../../utils/utils.dart';
import '../authentication/providers/user_provider.dart';
import 'dialogs/article_detail_dialog.dart';
import 'models/article_model.dart';
import 'widgets/comments/comment_section.dart';

class NewsArticleCard extends ConsumerStatefulWidget {
  final Article article;
  final bool preserveAspectRatio;

  const NewsArticleCard({
    Key? key,
    required this.article,
    this.preserveAspectRatio = false,
  }) : super(key: key);

  @override
  ConsumerState<NewsArticleCard> createState() => _NewsArticleCardState();
}

class _NewsArticleCardState extends ConsumerState<NewsArticleCard> {
  bool? _optimisticLiked;
  int? _optimisticLikeCount;

  @override
  Widget build(BuildContext context) {
    final articleAsync = ref.watch(articleStreamProvider(widget.article.id));
    final currentUser = ref.watch(userDataProvider).asData?.value;
    final isAdmin = ref.watch(isAdminProvider);

    return articleAsync.when(
      loading: () => _buildSkeleton(context),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text('Error loading article: $e'),
      ),
      data: (liveArticle) {
        const titleLimit = 30;
        const descLimit = 60;

        final title = liveArticle.title.length > titleLimit
            ? '${liveArticle.title.substring(0, titleLimit)}...'
            : liveArticle.title;

        final plain = _getPlainTextFromQuill(liveArticle.description);
        final desc = plain.length > descLimit
            ? '${plain.substring(0, descLimit)}...'
            : plain;

        final mobile = isMobile(context);
        final tablet = isTablet(context) && !mobile;

        // Liking logic
        final serverIsLiked =
            currentUser != null && liveArticle.likes.contains(currentUser.id);
        final serverLikeCount = liveArticle.likes.length;
        final isLiked = _optimisticLiked ?? serverIsLiked;
        final likeCount = _optimisticLikeCount ?? serverLikeCount;

        Future<void> toggleLike() async {
          if (currentUser == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Please sign in to like this.')),
            );
            return;
          }

          setState(() {
            _optimisticLiked = !isLiked;
            _optimisticLikeCount = likeCount + (isLiked ? -1 : 1);
          });

          try {
            await ref
                .read(articleRepositoryProvider)
                .toggleArticleLike(liveArticle.id, currentUser.id);
          } catch (e) {
            setState(() {
              _optimisticLiked = serverIsLiked;
              _optimisticLikeCount = serverLikeCount;
            });
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Could not update like: $e')),
              );
            }
          }
        }

        void openComments() {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) => CommentSection(article: liveArticle),
          );
        }

        // ───── CARD ────────────────────────────────────────────────
        return MouseRegion(
          cursor: SystemMouseCursors.click, // 👉 show pointer on hover
          child: GestureDetector(
            onTap: () => showDialog(
              context: context,
              builder: (_) => ArticleDetailDialog(article: liveArticle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ───── MEDIA ───────────────────────────────────────
                Stack(
                  children: [
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            spreadRadius: 1,
                            blurRadius: 3,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Hero(
                          tag: 'articleMedia_${liveArticle.id}',
                          child: AspectRatio(
                            aspectRatio:
                                mobile ? 16 / 9 : (tablet ? 4 / 3 : 16 / 9),
                            child: _buildArticleImage(context, liveArticle),
                          ),
                        ),
                      ),
                    ),
                    if (liveArticle.videoUrl?.isNotEmpty == true)
                      Positioned(
                        bottom: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Icon(Icons.play_arrow,
                              color: Colors.white, size: 20),
                        ),
                      ),
                    if (liveArticle.club != null)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blueGrey[800],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            liveArticle.club!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),

                // ───── TEXT ────────────────────────────────────────
                Text(
                  title,
                  style: GoogleFonts.roboto(
                    fontWeight: FontWeight.w800,
                    color: Colors.blueGrey,
                    fontSize: 16,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  desc,
                  style: GoogleFonts.roboto(
                    fontWeight: FontWeight.w400,
                    color: Colors.blueGrey,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    Text(
                      formatDate(liveArticle.date),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    if (isAdmin) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.remove_red_eye_outlined,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${liveArticle.viewedBy.length}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),

                // ───── ENGAGEMENT ──────────────────────
                Row(
                  children: [
                    // Like button
                    InkWell(
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4.0, vertical: 2.0),
                        child: Row(
                          children: [
                            Icon(
                              isLiked
                                  ? Icons.thumb_up
                                  : Icons.thumb_up_alt_outlined,
                              size: 16,
                              color: isLiked
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey[600],
                            ),
                            const SizedBox(width: 6),
                            Text('$likeCount',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[800],
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 7),
                    // Comment button
                    InkWell(
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4.0, vertical: 2.0),
                        child: Row(
                          children: [
                            const Icon(Icons.comment_outlined,
                                size: 16, color: Colors.grey),
                            const SizedBox(width: 6),
                            Text('${liveArticle.commentCount}',
                                style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[800],
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ───────────────────── Helpers ─────────────────────
  Widget _buildSkeleton(BuildContext ctx) => Skeletonizer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height:
                  isMobile(ctx) ? MediaQuery.of(ctx).size.width * 9 / 16 : 220,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            const SizedBox(height: 8),
            ...List.generate(
              3,
              (i) => Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 4),
                child: Container(
                  width: [150, 200, 80][i].toDouble(),
                  height: [16, 14, 12][i].toDouble(),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _buildArticleImage(BuildContext context, Article a) {
    final url = a.videoUrl?.isNotEmpty == true
        ? (a.thumbnailUrl?.isNotEmpty == true
            ? a.thumbnailUrl!
            : 'assets/images/ch_logo_main.png')
        : (a.imageUrl.isNotEmpty
            ? a.imageUrl
            : 'assets/images/ch_logo_main.png');

    return CachedNetworkImage(
      imageUrl: url,
      fit: widget.preserveAspectRatio ? BoxFit.contain : BoxFit.cover,
      width: double.infinity,
      fadeInDuration: const Duration(milliseconds: 300),
      fadeOutDuration: const Duration(milliseconds: 100),
      memCacheWidth: isMobile(context) ? 400 : 600,
      // Optimize memory usage
      memCacheHeight: isMobile(context) ? 225 : 338,
      // 16:9 aspect ratio
      placeholder: (_, __) => Skeletonizer(
        enabled: true,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.grey[300],
        ),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.grey[300],
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.image_not_supported, color: Colors.grey[500], size: 32),
            const SizedBox(height: 4),
            Text(
              'Image unavailable',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getPlainTextFromQuill(String? json) {
    if (json == null || json.isEmpty) return '';
    try {
      final delta = Delta.fromJson(jsonDecode(json));
      return delta
          .map((op) => op.data is String ? op.data as String : '')
          .join();
    } catch (_) {
      return '';
    }
  }
}

String formatDate(DateTime d) => '${d.month}/${d.day}/${d.year}';
