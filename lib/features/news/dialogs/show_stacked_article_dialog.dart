import 'package:flutter/material.dart';

import '../../club_news/widget/request_preview_card.dart';
import '../dialogs/add_article_dialog.dart';

void showStackedArticleDialog({
  required BuildContext context,
  required Map<String, dynamic> request,
  String? prefillTitle,
  String? prefillDescription,
  bool shouldGenerateImage = false,
  String? selectedClub,
  String? prefillImageUrl, // ✅ NEW
  Future<String?>? generateImageFuture, // ✅ NEW
  VoidCallback? onImageDone,
}) {
  showDialog(
    context: context,
    barrierColor: Colors.black54,
    builder: (context) {
      return Stack(
        alignment: Alignment.center,
        children: [
          // Drawer on left (behind)
          Positioned(
            left: 40,
            top: 60,
            bottom: 60,
            child: Material(
              elevation: 6,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 260,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: RequestPreviewCard(request: request),
              ),
            ),
          ),

          // Dialog on top
          AddArticleDialog(
            showPreview: false,
            requestData: request,
            prefillTitle: prefillTitle,
            prefillDescription: prefillDescription,
            shouldGenerateImage: shouldGenerateImage,
            selectedClub: selectedClub,
            prefillImageUrl: prefillImageUrl,
            // ✅ NEW
            generateImageFuture: generateImageFuture,
            // ✅ NEW
            onImageDone: onImageDone,
          ),
        ],
      );
    },
  );
}
