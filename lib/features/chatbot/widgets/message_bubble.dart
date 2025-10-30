// lib/features/chat/widgets/message_bubble.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../models/message_model.dart' as model;
import '../../news/dialogs/article_detail_dialog.dart';
import '../../news/models/article_model.dart';

class MessageBubble extends ConsumerWidget {
  const MessageBubble({
    Key? key,
    required this.message,
    required this.isUser,
    required this.profilePicture,
    required this.formatTimestamp,
    required this.onThumbsUp,
    required this.onThumbsDown,
    required this.onCopy,
    required this.onReport,
  }) : super(key: key);

  final model.Message message;
  final bool isUser;
  final String profilePicture;
  final String Function(DateTime) formatTimestamp;
  final VoidCallback onThumbsUp;
  final VoidCallback onThumbsDown;
  final VoidCallback onCopy;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool isArticleMessage =
        !isUser && message.articleId != null && message.articleId!.isNotEmpty;
    final bool isCourtney = !isUser;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment:
            isCourtney ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment:
                isCourtney ? MainAxisAlignment.start : MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isCourtney)
                _buildAvatar('assets/images/courtney_profile.png'),
              Flexible(
                child: isArticleMessage
                    ? _buildArticlePreview(context)
                    : _buildStandardTextBubble(),
              ),
              if (!isCourtney)
                _buildAvatar(profilePicture.isNotEmpty
                    ? profilePicture
                    : 'assets/images/default_profile.png'),
            ],
          ),
          if (isCourtney)
            MessageActionsRow(
              onThumbsUp: onThumbsUp,
              onThumbsDown: onThumbsDown,
              onCopy: onCopy,
              onReport: onReport,
            ),
        ],
      ),
    );
  }

  // No changes to this method
  Widget _buildArticlePreview(BuildContext context) {
    return GestureDetector(
      onTap: () async {
        if (message.articleId == null) return;

        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) =>
              const Center(child: CircularProgressIndicator()),
        );

        try {
          final doc = await FirebaseFirestore.instance
              .collection('businesses/courthouse_club_fitness/articles')
              .doc(message.articleId)
              .get();

          Navigator.pop(context); // Hide the loading indicator

          if (doc.exists) {
            final article = Article.fromFirestore(doc);

            showDialog(
              context: context,
              builder: (context) => ArticleDetailDialog(article: article),
            );
          }
        } catch (e) {
          Navigator.pop(context); // Hide loading indicator on error
          debugPrint("Error fetching article: $e");
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open article.')),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: Colors.grey.shade300,
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: Text(
                  message.content,
                  style: const TextStyle(color: Colors.black87),
                ),
              ),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.white.withOpacity(0.7),
                ),
                child: Row(
                  children: [
                    if (message.articleThumbnail != null &&
                        message.articleThumbnail!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          message.articleThumbnail!,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          loadingBuilder: (context, child, progress) =>
                              progress == null
                                  ? child
                                  : const SizedBox(
                                      width: 50,
                                      height: 50,
                                      child: Center(
                                          child: CircularProgressIndicator())),
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(Icons.image_not_supported, size: 50),
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message.articleTitle ?? 'View Article',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                formatTimestamp(message.timestamp),
                style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- THIS METHOD IS UPDATED ---
  Widget _buildStandardTextBubble() {
    // Define styles to be used by Linkify
    final textStyle = TextStyle(color: isUser ? Colors.white : Colors.black87);
    final linkStyle = TextStyle(
      color: isUser ? Colors.lightBlue.shade100 : Colors.blue.shade800,
      decoration: TextDecoration.underline,
    );

    return Container(
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: isUser ? Colors.blueAccent : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(12.0),
      ),
      child: Column(
        crossAxisAlignment:
            isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          SelectableLinkify(
            onOpen: (link) async {
              final uri = Uri.parse(link.url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              } else {
                debugPrint('Could not launch ${link.url}');
              }
            },
            text: message.content,
            style: textStyle,
            linkStyle: linkStyle,
          ),
          const SizedBox(height: 5),
          Text(
            formatTimestamp(message.timestamp),
            style: TextStyle(
              color: isUser ? Colors.white70 : Colors.black54,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  // No changes to this method
  Widget _buildAvatar(String imageUrl) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: CircleAvatar(
        radius: 16,
        backgroundImage: imageUrl.startsWith('http')
            ? NetworkImage(imageUrl)
            : AssetImage(imageUrl) as ImageProvider,
        onBackgroundImageError: (_, __) =>
            debugPrint('Error loading avatar: $imageUrl'),
      ),
    );
  }
}

class MessageActionsRow extends StatelessWidget {
  const MessageActionsRow({
    Key? key,
    required this.onThumbsUp,
    required this.onThumbsDown,
    required this.onCopy,
    required this.onReport,
  }) : super(key: key);

  final VoidCallback onThumbsUp;
  final VoidCallback onThumbsDown;
  final VoidCallback onCopy;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 48.0, top: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          // CHANGED: Pass a specific tooltip message for each button
          _buildActionButton(
            context,
            Icons.thumb_up_alt_outlined,
            'Good response',
            onThumbsUp,
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            context,
            Icons.thumb_down_alt_outlined,
            'Bad response',
            onThumbsDown,
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            context,
            Icons.copy_all_outlined,
            'Copy message',
            onCopy,
          ),
          const SizedBox(width: 8),
          _buildActionButton(
            context,
            Icons.flag_outlined,
            'Report issue',
            onReport,
          ),
        ],
      ),
    );
  }

  // CHANGED: This helper method now accepts a `tooltipMessage`
  Widget _buildActionButton(BuildContext context, IconData icon,
      String tooltipMessage, VoidCallback onPressed) {
    return Tooltip(
      message: tooltipMessage,
      // Use the passed message
      waitDuration: const Duration(milliseconds: 500),
      // Optional: delay before showing
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.all(6.0),
            child: Icon(
              icon,
              size: 18,
              color: Colors.grey.shade600,
            ),
          ),
        ),
      ),
    );
  }
}
