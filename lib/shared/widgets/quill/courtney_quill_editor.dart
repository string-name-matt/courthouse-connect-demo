// courtney_quill_editor.dart
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';

class CourtneyQuillEditor extends StatelessWidget {
  final quill.QuillController controller;
  final FocusNode focusNode;
  final bool autoFocus;
  final double height;
  final EdgeInsets padding;

  const CourtneyQuillEditor({
    super.key,
    required this.controller,
    required this.focusNode,
    this.autoFocus = false,
    this.height = 700,
    this.padding = const EdgeInsets.all(12),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        border: Border.all(color: Colors.blueGrey[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: quill.QuillEditor(
        controller: controller,
        focusNode: focusNode,
        scrollController: ScrollController(),
        config: quill.QuillEditorConfig(
          autoFocus: autoFocus,
          expands: false,
          padding: padding,
          enableInteractiveSelection: true,
          enableSelectionToolbar: true,
          showCursor: true,
          embedBuilders: [
            ...FlutterQuillEmbeds.editorBuilders(),
          ],
          customStyles: _viewerStyles(context),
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
}
