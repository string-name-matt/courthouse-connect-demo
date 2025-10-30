// lib/features/home/screens/home/news/widgets/media_picker_widget.dart

import 'dart:typed_data';

import 'package:flutter/material.dart';

/// A widget that allows users to pick media (image or video).
class MediaPickerWidget extends StatelessWidget {
  final Uint8List? mediaData;
  final String? mediaFileName;
  final bool isVideo;
  final VoidCallback onPickMedia;

  const MediaPickerWidget({
    Key? key,
    required this.mediaData,
    required this.mediaFileName,
    required this.isVideo,
    required this.onPickMedia,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPickMedia,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          height: isVideo ? 80 : 150,
          width: 280,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.blueGrey.shade100),
          ),
          child: mediaData == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate,
                          size: isVideo ? 48 : 48, color: Colors.grey[600]),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          textAlign: TextAlign.center,
                          'Tap to choose cover media (${isVideo ? 'video' : 'image'})',
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ),
                    ],
                  ),
                )
              : isVideo
                  ? Center(
                      child: Text(
                        mediaFileName ?? 'Video Selected',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.blueGrey[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        mediaData!,
                        fit: BoxFit.contain,
                      ),
                    ),
        ),
      ),
    );
  }
}
