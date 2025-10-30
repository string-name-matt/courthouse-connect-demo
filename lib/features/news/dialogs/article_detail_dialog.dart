import 'dart:convert';
import 'dart:html' as html;

import 'package:chewie/chewie.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../../../../../utils/utils.dart';
import '../../../models/user_model.dart';
import '../../authentication/providers/user_provider.dart';
import '../models/article_model.dart';
import '../providers/article_provider.dart';
import '../widgets/article_image_widget.dart';
import '../widgets/comments/comment_section.dart';
import '../widgets/custom_checkbox_builder.dart';
import 'edit_article_dialog.dart';

class ArticleDetailDialog extends ConsumerStatefulWidget {
  final Article article;

  const ArticleDetailDialog({Key? key, required this.article})
      : super(key: key);

  @override
  _ArticleDetailDialogState createState() => _ArticleDetailDialogState();
}

class _ArticleDetailDialogState extends ConsumerState<ArticleDetailDialog> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isVideoInitialized = false;
  bool _isVideoPlaying = false;
  bool _hasVideoPlayedOnce = false;

  // Optimistic like UI
  bool? _optimisticLiked;
  int? _optimisticLikeCount;

  @override
  void initState() {
    super.initState();

    // Defer view tracking until after the first frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final user = ref.read(userDataProvider).asData?.value;
        // Track view for non-video articles immediately
        if (widget.article.videoUrl == null ||
            widget.article.videoUrl!.isEmpty) {
          _trackView(widget.article, user);
        }
      }
    });

    if (widget.article.videoUrl != null &&
        widget.article.videoUrl!.isNotEmpty) {
      _videoController =
          VideoPlayerController.network(widget.article.videoUrl!);
      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: false,
        looping: false,
      );
      _videoController!.initialize().then((_) {
        if (mounted) {
          setState(() => _isVideoInitialized = true);
        }
      });
      _videoController!.addListener(() {
        if (mounted) {
          final isPlaying = _videoController!.value.isPlaying;
          if (isPlaying != _isVideoPlaying) {
            setState(() {
              _isVideoPlaying = isPlaying;
              if (isPlaying) {
                _hasVideoPlayedOnce = true;
              }
            });
            // Track view only when video starts playing
            if (isPlaying) {
              final user = ref.read(userDataProvider).asData?.value;
              _trackView(widget.article, user);
            }
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  void _trackView(Article article, UserModel? user) {
    if (user != null && !article.viewedBy.contains(user.id)) {
      ref.read(articleRepositoryProvider).addArticleView(article.id, user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final articleAsync = ref.watch(articleStreamProvider(widget.article.id));
    final isAdmin = ref.watch(isAdminProvider);
    final user = ref.watch(userDataProvider).asData?.value;
    final isClubDirector =
        (user?.jobTitle ?? '').toLowerCase() == 'club director';

    return articleAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(24.0),
        child: Text('Error loading article: $e'),
      ),
      data: (liveArticle) {
        if (_videoController == null &&
            liveArticle.videoUrl != null &&
            liveArticle.videoUrl!.isNotEmpty) {
          _videoController =
              VideoPlayerController.network(liveArticle.videoUrl!);
          _chewieController = ChewieController(
            videoPlayerController: _videoController!,
            autoPlay: false,
            looping: false,
          );
          _videoController!.initialize().then((_) {
            setState(() => _isVideoInitialized = true);
          });
          _videoController!.addListener(() {
            final playing = _videoController!.value.isPlaying;
            if (playing != _isVideoPlaying) {
              setState(() => _isVideoPlaying = playing);
            }
          });
        }

        return Dialog(
          insetPadding: const EdgeInsets.all(16),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isLargeScreen = constraints.maxWidth > 600;
              final dialogWidth = isLargeScreen ? 600.0 : constraints.maxWidth;

              return Container(
                width: dialogWidth,
                constraints: const BoxConstraints(maxHeight: 850),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ─── Media (video or image) ─────────────────────
                    Stack(
                      children: [
                        if (liveArticle.videoUrl != null &&
                            liveArticle.videoUrl!.isNotEmpty)
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(20)),
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: _buildVideoPlayer(liveArticle),
                            ),
                          )
                        else
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(20)),
                            child: AspectRatio(
                              aspectRatio: 16 / 9, // match card/video framing
                              child: ArticleImageWidget(
                                imageUrl: liveArticle.imageUrl.isNotEmpty
                                    ? liveArticle.imageUrl
                                    : 'assets/images/ch_logo_main.png',
                                isMobile: isMobile(context),
                                isTablet:
                                    isTablet(context) && !isMobile(context),
                              ),
                            ),
                          ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (isAdmin ||
                                  (isClubDirector &&
                                      liveArticle.club == user?.club))
                                IconButton(
                                  icon: const Icon(Icons.edit,
                                      color: Colors.orange),
                                  onPressed: () => _onEditPressed(liveArticle),
                                  tooltip: 'Edit Article',
                                ),
                              IconButton(
                                icon:
                                    const Icon(Icons.close, color: Colors.red),
                                onPressed: () => Navigator.of(context).pop(),
                                tooltip: 'Close',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // ─── Article Content ────────────────────────────
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 20),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    formatDate(liveArticle.date),
                                    style: GoogleFonts.roboto(
                                      fontSize: 14,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  if (isAdmin &&
                                      (liveArticle.startDateTime != null ||
                                          liveArticle.endDateTime != null))
                                    const SizedBox(width: 8),
                                  if (isAdmin &&
                                      (liveArticle.startDateTime != null ||
                                          liveArticle.endDateTime != null))
                                    Tooltip(
                                      message:
                                          'Ends on: ${liveArticle.endDateTime != null ? formatDateTime(liveArticle.endDateTime!) : "N/A"}',
                                      child: const Icon(
                                        Icons.info_outline,
                                        size: 16,
                                        color: Colors.blueGrey,
                                      ),
                                    ),
                                  if (isAdmin && liveArticle.isPinned)
                                    const SizedBox(width: 8),
                                  if (isAdmin && liveArticle.isPinned)
                                    const Tooltip(
                                      message: 'Pinned Article',
                                      child: Icon(
                                        Icons.push_pin,
                                        size: 16,
                                        color: Colors.blueGrey,
                                      ),
                                    ),
                                  if (isAdmin) const SizedBox(width: 8),
                                  if (isAdmin)
                                    Row(
                                      children: [
                                        const Icon(
                                            Icons.remove_red_eye_outlined,
                                            size: 14,
                                            color: Colors.grey),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${liveArticle.viewedBy.length}',
                                          style: const TextStyle(
                                              fontSize: 12, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                liveArticle.title,
                                style: GoogleFonts.roboto(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blueGrey[800],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(Icons.person_3,
                                      color: Colors.blueGrey, size: 12),
                                  const SizedBox(width: 4),
                                  Text(
                                    liveArticle.authorName ?? 'Courtney',
                                    style: GoogleFonts.roboto(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blueGrey[400],
                                    ),
                                  ),
                                ],
                              ),
                              
                              // Attachments section (moved after title/author)
                              if (liveArticle.attachments.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                _buildCompactAttachmentsSection(liveArticle.attachments),
                              ],
                              
                              const SizedBox(height: 16),
                              _buildQuillDescription(liveArticle.description),
                            ],
                          ),
                        ),
                      ),
                    ),

                    _buildActionButtons(liveArticle, user),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildVideoPlayer(Article article) {
    if (_videoController == null || !_videoController!.value.isInitialized) {
      return Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Container(color: Colors.white),
      );
    }

    // Show thumbnail and play button if video is initialized but hasn't played yet
    if (!_isVideoPlaying && !_hasVideoPlayedOnce) {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (article.thumbnailUrl != null && article.thumbnailUrl!.isNotEmpty)
            Image.network(
              article.thumbnailUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) =>
                  Container(color: Colors.black),
            )
          else
            Container(color: Colors.black), // Fallback to black if no thumbnail

          Center(
            child: FloatingActionButton(
              heroTag: 'article_video_play_fab',
              onPressed: () {
                _videoController!.play();
              },
              backgroundColor: Colors.white.withOpacity(0.8),
              child:
                  const Icon(Icons.play_arrow, color: Colors.black, size: 40),
            ),
          ),
        ],
      );
    }

    // Otherwise, show the Chewie player (video is playing or has played once and is now paused)
    return Chewie(controller: _chewieController!);
  }

  Widget _buildActionButtons(Article article, UserModel? user) {
    final serverIsLiked = user != null && article.likes.contains(user.id);
    final serverLikeCount = article.likes.length;

    final isLiked = _optimisticLiked ?? serverIsLiked;
    final likeCount = _optimisticLikeCount ?? serverLikeCount;

    Future<void> _toggleLike() async {
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please sign in to like this.')),
        );
        return;
      }

      // optimistic flip
      setState(() {
        _optimisticLiked = !isLiked;
        _optimisticLikeCount = likeCount + (isLiked ? -1 : 1);
      });

      try {
        await ref
            .read(articleRepositoryProvider)
            .toggleArticleLike(article.id, user.id);
        // Stream will reconcile
      } catch (e) {
        // revert on error
        setState(() {
          _optimisticLiked = serverIsLiked;
          _optimisticLikeCount = serverLikeCount;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update like: $e')),
        );
      }
    }

    void _openComments() {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) => CommentSection(article: article),
      );
    }

    final dividerColor = Theme.of(context).dividerColor.withOpacity(0.5);
    final commentCount = article.commentCount;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Divider(height: 12, thickness: 1, color: dividerColor),
          const SizedBox(height: 12),
          // Top summary row (only if there’s something to show)
          if (likeCount > 0 || commentCount > 0) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Likes (left)
                if (likeCount > 0)
                  Row(
                    children: [
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color:
                              Theme.of(context).primaryColor.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(Icons.thumb_up,
                            size: 14, color: Theme.of(context).primaryColor),
                      ),
                      const SizedBox(width: 5),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 150),
                        transitionBuilder: (c, a) =>
                            FadeTransition(opacity: a, child: c),
                        child: Text(
                          '$likeCount',
                          key: ValueKey(likeCount),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  )
                else
                  const SizedBox(width: 15),

                // Comments (right)
                if (commentCount > 0)
                  Text(
                    '$commentCount ${commentCount == 1 ? 'comment' : 'comments'}',
                    style: const TextStyle(color: Colors.grey),
                  )
                else
                  const SizedBox(width: 1),
              ],
            ),
            const SizedBox(height: 18),
          ],

          // Action buttons row
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: 'Like',
                  icon: Icons.thumb_up_alt_outlined,
                  activeIcon: Icons.thumb_up,
                  active: isLiked,
                  onTap: _toggleLike,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionButton(
                  label: 'Comment',
                  icon: Icons.comment_outlined,
                  active: false,
                  onTap: _openComments,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _onEditPressed(Article article) {
    showDialog(
      context: context,
      builder: (context) => EditArticleDialog(article: article),
    );
  }

  Widget _buildQuillDescription(String rawJson) {
    if (rawJson.isEmpty) {
      return const Text('No content');
    }
    try {
      final decodedJson = jsonDecode(rawJson);
      final document = quill.Document.fromJson(decodedJson);

      final readOnlyController = quill.QuillController(
        document: document,
        selection: const TextSelection.collapsed(offset: 0),
      );

      return quill.QuillEditor(
        controller: readOnlyController,
        focusNode: FocusNode(),
        scrollController: ScrollController(),
        config: quill.QuillEditorConfig(
          padding: EdgeInsets.zero,
          autoFocus: false,
          scrollable: true,
          expands: false,
          showCursor: false,
          enableInteractiveSelection: true,
          readOnlyMouseCursor: SystemMouseCursors.click,
          customStyles: customStyles,
          onLaunchUrl: _launchURL,
          embedBuilders: [
            ...FlutterQuillEmbeds.editorBuilders(),
          ],
        ),
      );
    } catch (e) {
      return Text(rawJson);
    }
  }

  Widget _buildCompactAttachmentsSection(List<ArticleAttachment> attachments) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: attachments.map((attachment) {
            return ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200), // Limit pill width
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _downloadAttachment(attachment),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: _getFileColor(attachment.type).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _getFileColor(attachment.type).withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _getFileIcon(attachment.type),
                          color: _getFileColor(attachment.type),
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            attachment.name,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: _getFileColor(attachment.type),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (attachment.sizeBytes != null) ...[
                          const SizedBox(width: 4),
                          Text(
                            '• ${_formatFileSize(attachment.sizeBytes!)}',
                            style: TextStyle(
                              fontSize: 11,
                              color:
                                  _getFileColor(attachment.type).withOpacity(0.7),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAttachmentsSection(List<ArticleAttachment> attachments) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.attach_file, color: Colors.blueGrey[600], size: 20),
              const SizedBox(width: 8),
              Text(
                'Attachments',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.blueGrey[800],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: attachments.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final attachment = attachments[index];
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _downloadAttachment(attachment),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _getFileIcon(attachment.type),
                          color: _getFileColor(attachment.type),
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                attachment.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (attachment.sizeBytes != null)
                                Text(
                                  _formatFileSize(attachment.sizeBytes!),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.download,
                          color: Colors.blueGrey[600],
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _downloadAttachment(ArticleAttachment attachment) {
    if (kIsWeb) {
      // Web: Open in new tab
      html.window.open(attachment.url, '_blank');
    } else {
      // Mobile/desktop: Open in external app/browser
      launchUrl(
        Uri.parse(attachment.url),
        mode: LaunchMode.externalApplication,
      );
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData _getFileIcon(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'xlsx':
      case 'xls':
        return Icons.table_chart;
      case 'csv':
        return Icons.grid_on;
      case 'docx':
      case 'doc':
        return Icons.description;
      case 'txt':
        return Icons.article;
      default:
        return Icons.attach_file;
    }
  }

  Color _getFileColor(String type) {
    switch (type.toLowerCase()) {
      case 'pdf':
        return Colors.red[600]!;
      case 'xlsx':
      case 'xls':
        return Colors.green[600]!;
      case 'csv':
        return Colors.blue[600]!;
      case 'docx':
      case 'doc':
        return Colors.blue[800]!;
      case 'txt':
        return Colors.grey[600]!;
      default:
        return Colors.blueGrey[600]!;
    }
  }

  void _launchURL(String url) async {
    try {
      if (kIsWeb) {
        // Web: Open in new tab
        html.window.open(url, '_blank');
      } else {
        // Mobile/desktop: Open in external app/browser
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
      }
    } catch (e) {
      throw 'Could not launch $url: $e';
    }
  }

  final customStyles = quill.DefaultStyles(
    paragraph: quill.DefaultTextBlockStyle(
      TextStyle(
        color: Colors.blueGrey[700],
        fontSize: 16,
        fontFamily: GoogleFonts.roboto().fontFamily,
        height: 1.3,
        fontWeight: FontWeight.normal,
      ),
      const quill.HorizontalSpacing(5.0, 5.0),
      const quill.VerticalSpacing(1.0, 1.0),
      const quill.VerticalSpacing(0.0, 0.0),
      null,
    ),
    lists: quill.DefaultListBlockStyle(
      TextStyle(
        color: Colors.blueGrey[600],
        fontSize: 16,
        fontFamily: GoogleFonts.roboto().fontFamily,
        height: 1,
        fontWeight: FontWeight.normal,
      ),
      const quill.HorizontalSpacing(0, 0),
      const quill.VerticalSpacing(3.0, 3.0),
      const quill.VerticalSpacing(3.0, 3.0),
      null,
      CustomCheckboxBuilder(),
      indentWidthBuilder: (block, context, indentLevel, baseIndentWidth) {
        return quill.HorizontalSpacing(
          baseIndentWidth(8.0, indentLevel),
          0.0,
        );
      },
      numberPointWidthBuilder: (baseWidth, indentLevel) {
        return baseWidth + (indentLevel * 8.0);
      },
    ),
    lineHeightNormal: const quill.DefaultTextBlockStyle(
      TextStyle(
        color: Colors.black,
        fontSize: 16,
      ),
      quill.HorizontalSpacing(5.0, 5.0),
      quill.VerticalSpacing(2.0, 2.0),
      quill.VerticalSpacing(0.0, 0.0),
      null,
    ),
  );

  String formatDate(DateTime date) => '${date.month}/${date.day}/${date.year}';

  String formatDateTime(DateTime dt) =>
      '${dt.month}/${dt.day}/${dt.year} at ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
}

// ─────────────────────────────────────────────────────────────────────────────
// Private pill-style action button (top-level, NOT nested)
// ─────────────────────────────────────────────────────────────────────────────
class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData? activeIcon;
  final bool active;
  final VoidCallback onTap;

  const _ActionButton({
    Key? key,
    required this.label,
    required this.icon,
    this.activeIcon,
    required this.active,
    required this.onTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = active ? scheme.primary : Colors.grey[700];
    final border = Theme.of(context).dividerColor.withOpacity(0.7);
    final bg = active ? scheme.primary.withOpacity(0.08) : Colors.transparent;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.transparent),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: active ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 120),
                child: Icon(
                  active ? (activeIcon ?? icon) : icon,
                  size: 20,
                  color: fg,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
