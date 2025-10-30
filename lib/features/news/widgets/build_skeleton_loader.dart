import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../authentication/providers/user_provider.dart';
import 'news_article_skeleton.dart'; // Import the previously extracted skeleton widget

class ImportantNewsSkeletonLoader extends ConsumerWidget {
  const ImportantNewsSkeletonLoader({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const double viewportFraction =
        0.25; // Same as the PageController's viewportFraction
    const double cardWidth =
        1680 * viewportFraction - 16; // Adjust based on maxWidth and padding

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1680),
        // Match the main layout's constraints
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Skeleton for the "Important News" header
            Row(
              children: [
                Skeletonizer(
                  child: Container(
                    height: 40,
                    width: 200, // Match the expected header width
                    color: Colors.grey[300],
                  ),
                ),
                const Spacer(),
                if (ref.watch(isAdminProvider))
                  Skeletonizer(
                    child: Container(
                      height: 40,
                      width: 120, // Match button width
                      color: Colors.grey[300],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            // Skeleton for the article cards
            SizedBox(
              height: 300, // Match the article card height
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: 4, // Number of skeleton cards to display
                itemBuilder: (context, index) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: SizedBox(
                      width: cardWidth, // Dynamically calculated card width
                      child:
                          NewsArticleSkeleton(), // Use the extracted skeleton widget
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
