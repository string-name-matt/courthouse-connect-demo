import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../shared/widgets/quill/custom_quill_toolbar.dart';

class ArticleContentSection extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final bool isLoading;
  final quill.QuillController quillController;
  final FocusNode editorFocusNode;
  final void Function(String) onTitleChanged;
  final TextEditingController titleController;
  final TextEditingController descriptionController;

  const ArticleContentSection({
    super.key,
    required this.formKey,
    required this.isLoading,
    required this.quillController,
    required this.editorFocusNode,
    required this.onTitleChanged,
    required this.titleController,
    required this.descriptionController,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Content',
              style: GoogleFonts.roboto(
                fontSize: 18,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Form(
              key: formKey,
              child: TextFormField(
                controller: titleController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Title',
                  labelStyle: TextStyle(color: Colors.blueGrey[700]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                ),
                validator: (value) =>
                value!.isEmpty ? 'Title is required' : null,
                onChanged: onTitleChanged,
              ),
            ),
            const SizedBox(height: 20),
            if (!isLoading) CustomQuillToolbar(controller: quillController),
            const SizedBox(height: 12),
            Container(
              height: 300,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blueGrey[200]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: quill.QuillEditor(
                controller: quillController,
                focusNode: editorFocusNode,
                scrollController: ScrollController(),
                config: quill.QuillEditorConfig(
                  padding: const EdgeInsets.all(10),
                  showCursor: true,
                  enableInteractiveSelection: true,
                  enableSelectionToolbar: true,
                  autoFocus: false,
                  expands: false,
                  readOnlyMouseCursor: SystemMouseCursors.text,
                  embedBuilders: [
                    ...FlutterQuillEmbeds.editorBuilders(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
