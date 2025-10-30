import 'dart:html' as html;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AttachmentView extends StatelessWidget {
  final List<Map<String, String>> attachments;

  const AttachmentView({super.key, required this.attachments});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Attachments",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children: attachments.map((attachment) {
            return ActionChip(
              avatar: const Icon(Icons.attach_file),
              label: Text(attachment['fileName'] ?? 'File'),
              onPressed: () async {
                final url = attachment['url'];
                if (url != null) {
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
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Could not open attachment: $e'),
                        ),
                      );
                    }
                  }
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}