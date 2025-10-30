import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../dialogs/media_library_dialog.dart';

final GlobalKey _tapAreaKey = GlobalKey();

class ArticleMediaSection extends StatefulWidget {
  final Uint8List? mediaData;
  final String? mediaFileName;
  final bool isVideo;
  final Uint8List? thumbnailData;
  final void Function(Uint8List bytes, String fileName, bool isVideo)
      onMediaPicked;
  final void Function(Uint8List thumbnailBytes) onThumbnailPicked;
  final void Function(String imageUrl)? onLibraryImageSelected;
  final VoidCallback? onGenerateImageTap;
  final String Function() getTitle;
  final String Function() getDescription;

  const ArticleMediaSection({
    super.key,
    required this.mediaData,
    required this.mediaFileName,
    required this.isVideo,
    required this.thumbnailData,
    required this.onMediaPicked,
    required this.onThumbnailPicked,
    required this.getTitle,
    required this.getDescription,
    this.onLibraryImageSelected,
    this.onGenerateImageTap,
  });

  @override
  State<ArticleMediaSection> createState() => _ArticleMediaSectionState();
}

class _ArticleMediaSectionState extends State<ArticleMediaSection> {
  bool _isPickingThumbnail = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            if (widget.mediaData == null && !_isPickingThumbnail)
              GestureDetector(
                key: _tapAreaKey,
                onTap: () async {
                  final renderBox = _tapAreaKey.currentContext!
                      .findRenderObject() as RenderBox;
                  final offset = renderBox.localToGlobal(Offset.zero);
                  final size = renderBox.size;

                  final selected = await showMenu<String>(
                    context: context,
                    position: RelativeRect.fromLTRB(
                      offset.dx,
                      offset.dy + size.height,
                      offset.dx + size.width,
                      offset.dy,
                    ),
                    items: [
                      const PopupMenuItem<String>(
                        value: 'upload',
                        child: Row(
                          children: [
                            Icon(Icons.upload_file,
                                color: Colors.blueGrey, size: 45),
                            SizedBox(width: 10),
                            Text('Upload Photo or Video'),
                          ],
                        ),
                      ),
                      const PopupMenuItem<String>(
                        value: 'library',
                        child: Row(
                          children: [
                            Icon(Icons.photo_library,
                                color: Colors.blueGrey, size: 45),
                            SizedBox(width: 10),
                            Text('Choose from Library'),
                          ],
                        ),
                      ),
                      PopupMenuItem<String>(
                        value: 'generate',
                        enabled: false, // Make this item inactive
                        child: Tooltip(
                          message: "In Development",
                          // Tooltip for inactive item
                          child: Row(
                            children: [
                              SvgPicture.asset(
                                'assets/images/courtney_solution_small.svg',
                                width: 45,
                                height: 45,
                              ),
                              const SizedBox(width: 10),
                              const Text('Generate with Courtney',
                                  style: TextStyle(color: Colors.grey)),
                              // Indicate inactivity visually
                            ],
                          ),
                        ),
                      ),
                    ],
                  );

                  if (selected == 'upload') {
                    final result = await FilePicker.platform.pickFiles(
                      type: FileType.media,
                      withData: true,
                    );
                    if (result != null && result.files.isNotEmpty) {
                      final file = result.files.single;
                      final fileBytes = file.bytes!;
                      final fileName = file.name;
                      final isVid = _isLikelyVideo(fileName);

                      widget.onMediaPicked(fileBytes, fileName, isVid);

                      if (isVid) {
                        // No auto-prompt for thumbnail — let user choose manually
                        // Optionally, you could show a flushbar/snackbar if you want:
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Please add a cover image for the video.'),
                            duration: Duration(seconds: 3),
                          ),
                        );
                      }
                    }
                  } else if (selected == 'library') {
                    final result = await showDialog<String?>(
                      context: context,
                      builder: (context) => const MediaLibraryDialog(),
                    );
                    
                    if (result != null) {
                      // User selected an image from the media library (URL is returned)
                      widget.onLibraryImageSelected?.call(result);
                    }
                  } else if (selected == 'generate') {
                    final shouldGenerate = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text("Generate Image?"),
                        content: const Text(
                          "Would you like Courtney to generate an image for this article based on the title and description you entered?",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text("Cancel"),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text("Generate",
                                style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );

                    if (shouldGenerate == true) {
                      final title = widget
                          .getTitle()
                          .replaceAll(RegExp(r'\s+'), ' ')
                          .trim();
                      final description = widget
                          .getDescription()
                          .replaceAll(RegExp(r'\s+'), ' ')
                          .trim();

                      if (title.length < 15 || description.length < 20) {
                        await showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text("Need More Info"),
                            content: const Text(
                              "Please enter at least 20 characters in both the title and description so Courtney has enough to work with.",
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text("OK"),
                              ),
                            ],
                          ),
                        );
                        return;
                      }

                      widget.onGenerateImageTap?.call();
                    }
                  }
                },
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Container(
                    height: 250,
                    width: 450,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.grey.shade100,
                    ),
                    child: Center(
                      child: Text(
                        'Tap to upload or generate image',
                        style: TextStyle(
                            color: Colors.grey.shade700,
                            fontStyle: FontStyle.italic),
                      ),
                    ),
                  ),
                ),
              )
            else if (widget.isVideo && widget.thumbnailData != null)
              Stack(
                alignment: Alignment.topRight,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      widget.thumbnailData!,
                      fit: BoxFit.cover,
                      height: 250,
                      width: 450,
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Video + Cover Selected',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: Colors.redAccent, size: 22),
                    tooltip: "Remove Video",
                    onPressed: () =>
                        widget.onMediaPicked(Uint8List(0), '', false),
                  )
                ],
              )
            else if (widget.isVideo && widget.thumbnailData == null)
              const Text('Video selected. Awaiting cover image...'),
          ],
        ),
      ),
    );
  }

  bool _isLikelyVideo(String fileName) {
    final ext = fileName.toLowerCase();
    return ext.endsWith('.mp4') ||
        ext.endsWith('.mov') ||
        ext.endsWith('.m4v') ||
        ext.endsWith('.avi') ||
        ext.endsWith('.wmv');
  }
}
