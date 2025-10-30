import 'dart:io' if (dart.library.io) 'dart:io' as io;

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;

import '../../../../../../utils/utils.dart';
import '../../../features/courtneys_corner/dialogs/image_manager_dialog.dart';
import '../../services/ai_help_article_formatter_service.dart';

class CustomQuillToolbar extends StatefulWidget {
  final quill.QuillController controller;

  const CustomQuillToolbar({Key? key, required this.controller})
      : super(key: key);

  @override
  State<CustomQuillToolbar> createState() => _CustomQuillToolbarState();
}

class _CustomQuillToolbarState extends State<CustomQuillToolbar> {
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updateToolbarState);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateToolbarState);
    super.dispose();
  }

  void _updateToolbarState() {
    final selectionStyle = widget.controller.getSelectionStyle();
    setState(() {
      _isBold = selectionStyle.attributes.containsKey('bold');
      _isItalic = selectionStyle.attributes.containsKey('italic');
      _isUnderline = selectionStyle.attributes.containsKey('underline');
    });
  }

  void _showAiHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Let Courtney Help"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Choose an enhancement:"),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.spellcheck),
                title: const Text("Fix spelling & grammar"),
                onTap: () {
                  Navigator.pop(context);
                  _runAiEnhancement(context, EnhancementMode.spellcheck);
                },
              ),
              // ListTile(
              //   leading: const Icon(Icons.format_shapes),
              //   title: const Text("Format as help article"),
              //   onTap: () {
              //     Navigator.pop(context);
              //     _runAiEnhancement(context, EnhancementMode.format);
              //   },
              // ),
              // ListTile(
              //   leading: const Icon(Icons.summarize),
              //   title: const Text("Summarize into bullet list"),
              //   onTap: () {
              //     Navigator.pop(context);
              //     _runAiEnhancement(context, EnhancementMode.summarize);
              //   },
              // ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
          ],
        );
      },
    );
  }

  void _runAiEnhancement(BuildContext hostContext, EnhancementMode mode) async {
    BuildContext? dialogContext;

    // 1) show the loading dialog and capture its context
    showDialog(
      context: hostContext,
      barrierDismissible: false,
      builder: (ctx) {
        dialogContext = ctx;
        return const AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 12),
              Text("Enhancing with AI..."),
            ],
          ),
        );
      },
    );

    // 2) perform your AI call
    final newDoc = await AiHelpArticleFormatterService.enhanceDocument(
      originalDoc: widget.controller.document,
      mode: mode,
    );

    // 3) pop the loading dialog *via its captured context*
    if (dialogContext != null) {
      Navigator.of(dialogContext!).pop();
    }

    // 4) no point continuing if this toolbar was unmounted
    if (!mounted) return;

    // 5) apply the result
    if (newDoc != null) {
      setState(() {
        widget.controller.document = newDoc;
      });
      ScaffoldMessenger.of(hostContext).showSnackBar(
        const SnackBar(content: Text("✨ Article updated with AI")),
      );
    } else {
      ScaffoldMessenger.of(hostContext).showSnackBar(
        const SnackBar(content: Text("⚠️ Failed to apply enhancement")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = isMobile(context) || isTablet(context);
    return isSmallScreen
        ? _buildCompactToolbar(context)
        : _buildFullToolbar(context);
  }

  Widget _buildFullToolbar(BuildContext context) {
    return Container(
      color: Colors.blueGrey[50],
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            IconButton(
                icon: const Icon(Icons.undo),
                tooltip: 'Undo',
                onPressed: () => widget.controller.undo()),
            IconButton(
                icon: const Icon(Icons.redo),
                tooltip: 'Redo',
                onPressed: () => widget.controller.redo()),
            const SizedBox(width: 10),
            _buildTextStyleButtons(),
            const SizedBox(width: 10),
            _buildAlignmentButtons(),
            const SizedBox(width: 10),
            _buildListButtons(),
            const SizedBox(width: 10),
            _buildLinkButtons(context),
            const SizedBox(width: 10),
            IconButton(
                icon: const Icon(Icons.color_lens),
                tooltip: 'Text Color',
                onPressed: () => _pickTextColor(context)),
            const SizedBox(width: 10),
            IconButton(
                icon: const Icon(Icons.format_clear),
                tooltip: 'Clear Formatting',
                onPressed: _clearFormatting),
            const SizedBox(width: 10),

            _buildImageButtons(), // ✅ NEW IMAGE BUTTONS
            IconButton(
              icon: const Icon(Icons.auto_fix_high_rounded),
              tooltip: 'Let Courtney Help',
              onPressed: () => _showAiHelpDialog(context),
            ),
            const SizedBox(width: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactToolbar(BuildContext context) {
    return Container(
      color: Colors.blueGrey[50],
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 5),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            IconButton(
              icon: const Icon(Icons.auto_fix_high_rounded),
              tooltip: 'Let Courtney Help',
              onPressed: () => _showAiHelpDialog(context),
            ),
            IconButton(
                icon: const Icon(Icons.undo),
                tooltip: 'Undo',
                onPressed: () => widget.controller.undo()),
            IconButton(
                icon: const Icon(Icons.redo),
                tooltip: 'Redo',
                onPressed: () => widget.controller.redo()),
            IconButton(
                icon: const Icon(Icons.format_bold),
                tooltip: 'Bold',
                onPressed: () => _toggleStyle(quill.Attribute.bold, _isBold)),
            IconButton(
                icon: const Icon(Icons.format_italic),
                tooltip: 'Italic',
                onPressed: () =>
                    _toggleStyle(quill.Attribute.italic, _isItalic)),
            IconButton(
                icon: const Icon(Icons.format_underline),
                tooltip: 'Underline',
                onPressed: () =>
                    _toggleStyle(quill.Attribute.underline, _isUnderline)),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'Clear Formatting') {
                  _clearFormatting();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                    value: 'Clear Formatting', child: Text('Clear Formatting'))
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageButtons() {
    return Row(
      children: [
        IconButton(
            icon: const Icon(Icons.image),
            tooltip: 'Insert Image',
            onPressed: _selectImage),
      ],
    );
  }

  Future<void> _selectImage() async {
    showDialog(
      context: context,
      builder: (context) => ImageManagerDialog(
        onImageSelected: (String imageUrl) {
          _insertImage(imageUrl);
        },
      ),
    );
  }

  Future<String> _uploadImage(io.File file) async {
    String fileName = file.path.split('/').last;
    Reference ref =
        FirebaseStorage.instance.ref().child('quill_images/$fileName');

    UploadTask uploadTask = ref.putFile(file);
    TaskSnapshot snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  Future<String> _uploadImageWeb(Uint8List fileBytes, String fileName) async {
    String storagePath = 'quill_images/$fileName';
    Reference ref = FirebaseStorage.instance.ref().child(storagePath);

    // ✅ Upload as bytes (since File objects don't exist in Web)
    UploadTask uploadTask = ref.putData(fileBytes);
    TaskSnapshot snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  final List<String> uploadedImageUrls = []; // Track uploaded images

  void _insertImage(String imageUrl) {
    final index = widget.controller.selection.baseOffset; // Insert at cursor
    final length = widget.controller.selection.extentOffset - index;

    // ✅ Insert image with default width/height
    widget.controller.replaceText(
      index,
      length,
      quill.BlockEmbed.image(imageUrl),
      null,
    );

    // ✅ Ensure no forced center alignment (default to left)
    widget.controller.formatText(
      index,
      1,
      quill.Attribute.fromKeyValue(
          'style', 'width: 150px; height: 100px; text-align: left;'),
    );
  }

  void _insertImageWithAlignment(String alignment) {
    final index = widget.controller.selection.baseOffset;
    final length = widget.controller.selection.extentOffset - index;
    String imageUrl = ""; // Placeholder, update with selected image URL
    if (imageUrl.isEmpty) return; // Ensure an image is selected first
    widget.controller
        .replaceText(index, length, quill.BlockEmbed.image(imageUrl), null);
    widget.controller.formatText(
        index, length, quill.Attribute.fromKeyValue('align', alignment));
  }

  void _clearFormatting() {
    final selection = widget.controller.selection;
    if (!selection.isCollapsed) {
      widget.controller.formatText(
          selection.start,
          selection.end - selection.start,
          quill.Attribute.clone(quill.Attribute.header, null));
      widget.controller
          .formatSelection(quill.Attribute.clone(quill.Attribute.bold, null));
      widget.controller
          .formatSelection(quill.Attribute.clone(quill.Attribute.italic, null));
      widget.controller.formatSelection(
          quill.Attribute.clone(quill.Attribute.underline, null));
      widget.controller.formatSelection(
          quill.Attribute.clone(quill.Attribute.strikeThrough, null));
      widget.controller
          .formatSelection(quill.Attribute.clone(quill.Attribute.color, null));
      widget.controller.formatSelection(
          quill.Attribute.clone(quill.Attribute.background, null));
      widget.controller
          .formatSelection(quill.Attribute.clone(quill.Attribute.link, null));
      widget.controller
          .formatSelection(quill.Attribute.clone(quill.Attribute.align, null));
    }
  }

  // void _removeImageAtCursor() {
  //   final selection = widget.controller.selection;
  //   if (selection.baseOffset < 0) {
  //     print("❌ Error: No image selected.");
  //     return;
  //   }
  //
  //   final delta = widget.controller.document.toDelta();
  //   int imageIndex = selection.baseOffset;
  //
  //   // ✅ Find image embed at cursor position
  //   final embed = delta.toList().lastWhereOrNull(
  //         (op) =>
  //             op.isInsert &&
  //             op.data is Map &&
  //             (op.data as Map).containsKey('image') &&
  //             delta.toList().indexOf(op) <= imageIndex, // ✅ Find closest image
  //       );
  //
  //   if (embed == null) {
  //     print("❌ No image found at offset: $imageIndex");
  //     return;
  //   }
  //
  //   final String imageUrl = (embed.data as Map)['image'];
  //
  //   // ✅ Remove from editor
  //   widget.controller.replaceText(imageIndex, 1, '', null);
  //
  //   // ✅ Remove from Firebase Storage
  //   _deleteImageFromFirebase(imageUrl);
  // }
  //
  // Future<void> _deleteImageFromFirebase(String imageUrl) async {
  //   try {
  //     Uri uri = Uri.parse(imageUrl);
  //     String path =
  //         uri.pathSegments.sublist(1).join('/'); // ✅ Ensure correct path
  //
  //     await FirebaseStorage.instance.ref(path).delete();
  //     print("✅ Deleted image: $imageUrl");
  //   } catch (e) {
  //     print("❌ Error deleting image: $e");
  //   }
  // }

  Widget _buildTextStyleButtons() {
    return Row(
      children: [
        IconButton(
          icon: Icon(
            Icons.format_bold,
            color: _isBold ? Colors.blue : Colors.black,
          ),
          tooltip: 'Bold',
          onPressed: () => _toggleStyle(quill.Attribute.bold, _isBold),
        ),
        IconButton(
          icon: Icon(
            Icons.format_italic,
            color: _isItalic ? Colors.blue : Colors.black,
          ),
          tooltip: 'Italic',
          onPressed: () => _toggleStyle(quill.Attribute.italic, _isItalic),
        ),
        IconButton(
          icon: Icon(
            Icons.format_underline,
            color: _isUnderline ? Colors.blue : Colors.black,
          ),
          tooltip: 'Underline',
          onPressed: () =>
              _toggleStyle(quill.Attribute.underline, _isUnderline),
        ),
      ],
    );
  }

  void _toggleStyle(quill.Attribute<dynamic> attribute, bool isActive) {
    widget.controller.formatSelection(
      isActive ? quill.Attribute.clone(attribute, null) : attribute,
    );
  }

  Widget _buildListButtons() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.format_list_bulleted),
          tooltip: 'Bullet List',
          onPressed: () =>
              widget.controller.formatSelection(quill.Attribute.ul),
        ),
        IconButton(
          icon: const Icon(Icons.format_list_numbered),
          tooltip: 'Numbered List',
          onPressed: () =>
              widget.controller.formatSelection(quill.Attribute.ol),
        ),
      ],
    );
  }

  Widget _buildLinkButtons(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.link),
          tooltip: 'Insert Link',
          onPressed: () => _promptForLink(context),
        ),
        IconButton(
          icon: const Icon(Icons.link_off),
          tooltip: 'Remove Link',
          onPressed: () => widget.controller.formatSelection(
            quill.Attribute.fromKeyValue('link', null),
          ),
        ),
      ],
    );
  }

  Widget _buildAlignmentButtons() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.format_align_left), // Default icon for alignment
      tooltip: 'Alignment',
      onSelected: (value) {
        switch (value) {
          case 'Align Left':
            widget.controller.formatSelection(
              quill.Attribute.fromKeyValue('align', 'left'),
            );
            break;
          case 'Align Center':
            widget.controller.formatSelection(
              quill.Attribute.fromKeyValue('align', 'center'),
            );
            break;
          case 'Align Right':
            widget.controller.formatSelection(
              quill.Attribute.fromKeyValue('align', 'right'),
            );
            break;
          case 'Clear Alignment':
            widget.controller.formatSelection(
              quill.Attribute.fromKeyValue('align', null),
            );
            break;
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'Align Left',
          child: Row(
            children: [
              Icon(Icons.format_align_left),
              SizedBox(width: 8),
              Text('Align Left'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'Align Center',
          child: Row(
            children: [
              Icon(Icons.format_align_center),
              SizedBox(width: 8),
              Text('Align Center'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'Align Right',
          child: Row(
            children: [
              Icon(Icons.format_align_right),
              SizedBox(width: 8),
              Text('Align Right'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'Clear Alignment',
          child: Row(
            children: [
              Icon(Icons.format_clear),
              SizedBox(width: 8),
              Text('Clear Alignment'),
            ],
          ),
        ),
      ],
    );
  }

  void _promptForLink(BuildContext context) async {
    final link = await showDialog<String?>(
      context: context,
      builder: (ctx) => _LinkDialog(),
    );
    if (link == null || link.trim().isEmpty) return;

    widget.controller
        .formatSelection(quill.Attribute.fromKeyValue('link', link));
  }

  void _pickTextColor(BuildContext context) async {
    final color = await showDialog<Color?>(
      context: context,
      builder: (ctx) => const _ColorPickerDialog(),
    );
    if (color == null) return;

    final hex =
        '#${color.value.toRadixString(16).padLeft(8, '0').substring(2)}';
    widget.controller
        .formatSelection(quill.Attribute.fromKeyValue('color', hex));
  }
}

/// A simple dialog to enter a link URL.
class _LinkDialog extends StatefulWidget {
  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  final _linkController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Insert a Link'),
      content: TextField(
        controller: _linkController,
        decoration: const InputDecoration(
          labelText: 'URL',
          hintText: 'https://example.com',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final link = _linkController.text.trim();
            Navigator.of(context).pop(link);
          },
          child: const Text('Insert'),
        ),
      ],
    );
  }
}

/// A simple color picker dialog (just a few preset colors).
/// For a more robust color picker, consider packages like flutter_colorpicker.
class _ColorPickerDialog extends StatelessWidget {
  const _ColorPickerDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final colors = [
      Colors.black,
      Colors.blueGrey,
      Colors.red,
      Colors.green,
      Colors.blue,
      Colors.yellow,
      Colors.orange,
      Colors.purple,
      Colors.teal,
    ];

    return AlertDialog(
      title: const Text('Pick a Color'),
      content: SingleChildScrollView(
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: colors.map((color) {
            return InkWell(
              onTap: () => Navigator.of(context).pop(color),
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: color,
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        )
      ],
    );
  }
}
