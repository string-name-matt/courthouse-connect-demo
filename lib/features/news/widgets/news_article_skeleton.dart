// Skeleton widget for articles remains unchanged
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../../../../utils/utils.dart';

class NewsArticleSkeleton extends StatelessWidget {
  const NewsArticleSkeleton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 20,
            width: isMobile(context)
                ? MediaQuery.of(context).size.width * 0.3
                : 100,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 4),
          Container(
            height: 14,
            width: isMobile(context)
                ? MediaQuery.of(context).size.width * 0.3
                : 100,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 4),
          Container(
            height: 12,
            width: isMobile(context)
                ? MediaQuery.of(context).size.width * 0.3
                : 100,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 4),
          Container(
            height: 12,
            width: isMobile(context)
                ? MediaQuery.of(context).size.width * 0.3
                : 100,
            color: Colors.grey[300],
          ),
        ],
      ),
    );
  }
}
