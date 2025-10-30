// lib/features/home/screens/home/news/widgets/article_image_widget.dart

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// A widget that displays an article's image adaptively based on device type.
class ArticleImageWidget extends StatelessWidget {
  final String imageUrl;
  final bool isMobile;
  final bool isTablet;
  final BorderRadius borderRadius;

  const ArticleImageWidget({
    Key? key,
    required this.imageUrl,
    required this.isMobile,
    required this.isTablet,
    this.borderRadius = const BorderRadius.vertical(top: Radius.circular(20)),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (isMobile || isTablet) {
      // Use an aspect ratio for mobile/tablet so images are not overly cropped.
      // For mobile, we use 16:9. For tablet, we use 4:3.
      final aspectRatio = isMobile ? 16 / 9 : 4 / 3;
      return ClipRRect(
        borderRadius: borderRadius,
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(),
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey[300],
              child: const Icon(Icons.error, size: 50),
            ),
          ),
        ),
      );
    } else {
      // Desktop: use a fixed-height container for consistent layout
      return ClipRRect(
        borderRadius: borderRadius,
        child: SizedBox(
          height: 250,
          width: double.infinity,
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.cover,
            placeholder: (context, url) => const Center(
              child: CircularProgressIndicator(),
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey[300],
              child: const Icon(Icons.error, size: 50),
            ),
          ),
        ),
      );
    }
  }
}
