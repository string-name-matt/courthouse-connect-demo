import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:url_launcher/url_launcher.dart';

class CourtneyQuillViewer extends StatelessWidget {
  final quill.QuillController controller;

  const CourtneyQuillViewer({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: <LogicalKeySet, Intent>{
        LogicalKeySet(LogicalKeyboardKey.control, LogicalKeyboardKey.keyC):
            const CopySelectionIntent(),
        LogicalKeySet(LogicalKeyboardKey.meta, LogicalKeyboardKey.keyC):
            const CopySelectionIntent(),
      },
      child: Actions(
        actions: {
          CopySelectionIntent:
              CallbackAction<CopySelectionIntent>(onInvoke: (intent) {
            final selection = controller.selection;
            final fullText =
                controller.document.getPlainText(0, controller.document.length);
            final selectedText =
                fullText.substring(selection.start, selection.end);
            Clipboard.setData(ClipboardData(text: selectedText));
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Copied to clipboard')),
            );
            return null;
          }),
        },
        child: Focus(
          canRequestFocus: !isMobile(),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTapDown:
                isMobile() ? (_) => FocusScope.of(context).unfocus() : null,
            child: quill.QuillEditor(
              controller: controller,
              scrollController: ScrollController(),
              focusNode: FocusNode(),
              config: quill.QuillEditorConfig(
                expands: false,
                padding: EdgeInsets.zero,
                enableInteractiveSelection: true,
                enableSelectionToolbar: false,
                showCursor: false,
                onLaunchUrl: _launchURL,
                embedBuilders: [
                  ...FlutterQuillEmbeds.editorBuilders(),
                ],
                // 🔥 Increase line-height here
                customStyles: _viewerStyles(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Tweak these numbers to taste
  quill.DefaultStyles _viewerStyles(BuildContext context) {
    return const quill.DefaultStyles(
      // Body text (paragraphs)
      paragraph: quill.DefaultTextBlockStyle(
        TextStyle(
          fontSize: 16,
          height: 1.3, // ← line-height multiple
        ),
        quill.HorizontalSpacing(0, 0),
        quill.VerticalSpacing(2, 2),
        quill.VerticalSpacing(0, 0),
        null,
      ),
      // Bulleted/numbered/check lists
      lists: quill.DefaultListBlockStyle(
        TextStyle(
          fontSize: 16,
          height: 1.3, // ← keep lists consistent with body
        ),
        quill.HorizontalSpacing(0, 0),
        quill.VerticalSpacing(2, 2),
        quill.VerticalSpacing(0, 0),
        null,
        null, // checkbox builder (use default)
      ),
      // Optional: headings with a little extra breathing room
      h1: quill.DefaultTextBlockStyle(
        TextStyle(fontSize: 28, height: 1.1, fontWeight: FontWeight.w700),
        quill.HorizontalSpacing(0, 0),
        quill.VerticalSpacing(10, 6),
        quill.VerticalSpacing(0, 0),
        null,
      ),
      h2: quill.DefaultTextBlockStyle(
        TextStyle(fontSize: 22, height: 1.3, fontWeight: FontWeight.w700),
        quill.HorizontalSpacing(0, 0),
        quill.VerticalSpacing(8, 4),
        quill.VerticalSpacing(0, 0),
        null,
      ),
      h3: quill.DefaultTextBlockStyle(
        TextStyle(fontSize: 18, height: 1.3, fontWeight: FontWeight.w600),
        quill.HorizontalSpacing(0, 0),
        quill.VerticalSpacing(6, 4),
        quill.VerticalSpacing(0, 0),
        null,
      ),
    );
  }

  void _launchURL(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  bool isMobile() =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

class CopySelectionIntent extends Intent {
  const CopySelectionIntent();
}
