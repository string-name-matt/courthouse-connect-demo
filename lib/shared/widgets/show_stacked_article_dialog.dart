import 'package:flutter/material.dart';

import '../../features/club_news/widget/request_preview_card.dart';
import '../../features/news/dialogs/add_article_dialog.dart'; // for type compatibility if needed

Future<void> showStackedArticleDialog(
    {required BuildContext context,
    required Map<String, dynamic> request,
    String? prefillTitle,
    String? prefillDescription,
    String? prefillClub,
    String? selectedClub,
    String? prefillImageUrl,
    Future<String?>? generateImageFuture, // ✅ NEW
    VoidCallback? onImageDone,
    required bool shouldGenerateImage}) {
  return showGeneralDialog(
    context: context,
    barrierDismissible: false,
    // disable tap-outside dismiss
    barrierLabel: 'StackedArticleDialog',
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (context, animation, secondaryAnimation) {
      return WillPopScope(
        onWillPop: () async {
          // When user presses system back button, close the route
          return true;
        },
        child: SafeArea(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // The side preview appears on the left and slides in.
              Positioned(
                left: 0,
                top: 50,
                bottom: 50,
                child: AnimatedBuilder(
                  animation: animation,
                  builder: (context, child) {
                    // Slide from left: starts off-screen (-300) and moves to 0.
                    final offset = (1.0 - animation.value) * 300;
                    return Transform.translate(
                      offset: Offset(-offset, 0),
                      child: child,
                    );
                  },
                  child: Container(
                    width: 300,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(16),
                        bottomRight: Radius.circular(16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 12,
                          offset: const Offset(1, 0),
                        ),
                      ],
                    ),
                    child: RequestPreviewCard(request: request),
                  ),
                ),
              ),
              // The add article dialog is centered.
              AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  return Transform.scale(
                    scale:
                        Tween<double>(begin: 0.8, end: 1.0).evaluate(animation),
                    child: Opacity(
                      opacity: animation.value,
                      child: child,
                    ),
                  );
                },
                child: AddArticleDialog(
                  showPreview: false,
                  requestData: request,
                  prefillTitle: prefillTitle,
                  prefillDescription: prefillDescription,
                  prefillImageUrl: prefillImageUrl,
                  shouldGenerateImage: shouldGenerateImage,
                  selectedClub: selectedClub,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
