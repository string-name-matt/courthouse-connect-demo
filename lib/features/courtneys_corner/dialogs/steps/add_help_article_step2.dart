import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/widgets/quill/custom_quill_toolbar.dart';

class AddHelpArticleStep2 extends StatelessWidget {
  final quill.QuillController quillController;
  final FocusNode quillFocusNode;

  const AddHelpArticleStep2({
    super.key,
    required this.quillController,
    required this.quillFocusNode,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Article Content",
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.primary,
              ),
        ),
        const SizedBox(height: 20),

        // Toolbar
        CustomQuillToolbar(controller: quillController),
        const SizedBox(height: 16),

        // Editor
        Expanded(
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20), // Increased padding
              child: quill.QuillEditor(
                controller: quillController,
                scrollController: ScrollController(),
                focusNode: quillFocusNode,
                config: quill.QuillEditorConfig(
                  autoFocus: false,
                  expands: true,
                  padding: const EdgeInsets.all(10), // Inner padding for editor content
                  enableInteractiveSelection: true,
                  enableSelectionToolbar: true,
                  showCursor: true,
                  onLaunchUrl: _launchURL,
                  embedBuilders: [
                    ...FlutterQuillEmbeds.editorBuilders(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
