import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:ch_connect/features/authentication/providers/user_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/widgets/quill/courtney_quill_editor.dart';
import '../../../shared/widgets/quill/courtney_quill_viewer.dart';
import '../../../shared/widgets/quill/custom_quill_toolbar.dart';
import '../../../utils/utils.dart';
import '../models/help_article_model.dart';
import '../providers/category_provider.dart';
import '../providers/help_article_provider.dart';

class HelpArticleView extends ConsumerStatefulWidget {
  final HelpArticle article;
  final VoidCallback onBack;
  final quill.QuillController quillController;

  const HelpArticleView({
    super.key,
    required this.article,
    required this.onBack,
    required this.quillController,
  });

  @override
  ConsumerState<HelpArticleView> createState() => _HelpArticleViewState();
}

class _HelpArticleViewState extends ConsumerState<HelpArticleView> {
  bool _isEditing = false;
  HelpArticle? _originalArticleState;
  DateTime? _expirationDate;

  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _keywordController;

  final FocusNode _keywordFocus = FocusNode();
  final FocusNode _editorFocusNode = FocusNode();

  List<String> _allRoles = [];
  List<String> _allSubcategories = [];
  List<String> _allKeywords = [];
  List<Map<String, dynamic>> _allCategories = [];

  List<String> _selectedKeywords = [];
  List<String> _selectedRoles = [];
  String? _selectedCategory;
  String? _selectedSubcategory;
  List<Map<String, String>> _attachments = [];

  @override
  void initState() {
    super.initState();
    _initializeFields();
    _fetchMetadata();
    _fetchRoles();
    if (widget.article.categoryId.isNotEmpty) {
      // Ensure the category name is loaded
      CategoryProvider.fetchCategoryName(widget.article.categoryId, ref);
    }
  }

  @override
  void didUpdateWidget(covariant HelpArticleView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.article.id != widget.article.id) {
      _initializeFields();
      _isEditing = false; // Reset editing state on article change
      if (widget.article.categoryId.isNotEmpty) {
        // Ensure the category name is loaded for the new article
        CategoryProvider.fetchCategoryName(widget.article.categoryId, ref);
      }
    }
  }

  bool _hasUnsavedChanges() {
    if (!_isEditing || _originalArticleState == null) return false;

    final currentContent =
        jsonEncode(widget.quillController.document.toDelta().toJson());
    final originalContent = jsonEncode(_originalArticleState!.content);

    final areKeywordsSame = const DeepCollectionEquality()
        .equals(_selectedKeywords, _originalArticleState!.keywords);
    final areRolesSame = const DeepCollectionEquality()
        .equals(_selectedRoles, _originalArticleState!.restrictedToRoles);
    final areAttachmentsSame = const DeepCollectionEquality()
        .equals(_attachments, _originalArticleState!.attachments);

    return _titleController.text != _originalArticleState!.title ||
        _descriptionController.text != _originalArticleState!.description ||
        _selectedCategory != _originalArticleState!.categoryId ||
        _selectedSubcategory != _originalArticleState!.subcategoryId ||
        !areKeywordsSame ||
        !areRolesSame ||
        !areAttachmentsSame ||
        currentContent != originalContent;
  }

  Future<bool> _onWillPop() async {
    if (_hasUnsavedChanges()) {
      final shouldPop = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Discard Changes?'),
          content: const Text(
              'You have unsaved changes. Are you sure you want to exit?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Discard'),
            ),
          ],
        ),
      );
      return shouldPop ?? false;
    }
    return true;
  }

  void _initializeFields() {
    _titleController = TextEditingController(text: widget.article.title);
    _descriptionController =
        TextEditingController(text: widget.article.description);
    _keywordController = TextEditingController();
    _keywordFocus.addListener(() {
      if (_keywordFocus.hasFocus) {
        _keywordController.clear();
      }
    });
    _expirationDate = widget.article.expirationDate;
    _selectedCategory = widget.article.categoryId;
    _selectedSubcategory = widget.article.subcategoryId;
    _selectedKeywords = List.from(widget.article.keywords);
    _selectedRoles = widget.article.restrictedToRoles.isNotEmpty
        ? List.from(widget.article.restrictedToRoles)
        : ["All"];
    _attachments = List.from(widget.article.attachments);
  }

  Future<void> _fetchRoles() async {
    final users = await FirebaseFirestore.instance
        .collection('businesses/courthouse_club_fitness/authorized_users')
        .get();

    final roles = users.docs
        .map((doc) => doc.data()['jobTitle']?.toString().trim())
        .where((role) => role != null && role.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    setState(() => _allRoles = ["All", ...roles.cast<String>()]);
  }

  Future<void> _fetchMetadata() async {
    final categoriesSnapshot = await FirebaseFirestore.instance
        .collection("businesses/courthouse_club_fitness/help_categories")
        .get();

    final articlesSnapshot = await FirebaseFirestore.instance
        .collection("businesses/courthouse_club_fitness/help_articles")
        .get();

    final subcategories = <String>{};
    final keywords = <String>{};

    for (var doc in articlesSnapshot.docs) {
      final data = doc.data();
      final subId = data["subcategoryId"]?.toString();
      if (subId != null && subId.isNotEmpty) subcategories.add(subId);
      final docKeywords = List<String>.from(data["keywords"] ?? []);
      keywords.addAll(docKeywords.map((k) => k.toString()));
    }

    setState(() {
      _allSubcategories = subcategories.toList()..sort();
      _allKeywords = keywords.toList()..sort();
      _allCategories = categoriesSnapshot.docs
          .map((doc) => {"id": doc.id, "name": doc["name"] ?? doc.id})
          .toList()
        ..sort((a, b) => a["name"]!.compareTo(b["name"]!));
    });
  }

  @override
  Widget build(BuildContext context) {
    final categoryNames = ref.watch(categoryNamesProvider);

    return PopScope(
      canPop: !_hasUnsavedChanges(),
      onPopInvoked: (didPop) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop) {
          Navigator.pop(context);
        }
      },
      child: Column(
        children: [
          // Custom AppBar
          SizedBox(
            height: kToolbarHeight,
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, size: 20),
                  onPressed: () async {
                    if (await _onWillPop()) {
                      widget.onBack();
                    }
                  },
                ),
                const SizedBox(width: 6),
                Text("Help Article",
                    style: GoogleFonts.getFont('Lato', fontSize: 18)),
                const Spacer(),
                if (_isEditing) ...[
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.blue.shade100,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    icon: const Icon(Icons.save, size: 18, color: Colors.blue),
                    label: Text("Save",
                        style: GoogleFonts.getFont('Lato',
                            color: Colors.blue, fontWeight: FontWeight.w600)),
                    onPressed: _saveArticle,
                  ),
                  const SizedBox(width: 10),
                  TextButton.icon(
                    icon: const Icon(Icons.close, size: 18),
                    label: Text("Cancel", style: GoogleFonts.getFont('Lato')),
                    onPressed: _handleCancel,
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: Colors.red),
                    label: Text("Delete",
                        style: GoogleFonts.getFont('Lato', color: Colors.red)),
                    onPressed: _confirmDeleteArticle,
                  ),
                ] else if (ref.watch(isAdminProvider)) ...[
                  TextButton.icon(
                    icon: const Icon(Icons.edit, size: 18),
                    label: Text("Edit", style: GoogleFonts.getFont('Lato')),
                    onPressed: _toggleEditing,
                  ),
                ],
              ],
            ),
          ),
          // Body
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.only(right: isMobile(context) ? 0 : 280.0),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1100),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildTextFields(categoryNames),
                          const SizedBox(height: 16),
                          _buildEditor(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toggleEditing() {
    setState(() {
      _isEditing = !_isEditing;
      if (_isEditing) {
        // Store the original state when starting to edit
        final rawContent =
            jsonDecode(jsonEncode(widget.quillController.document.toDelta()));
        _originalArticleState = widget.article.copyWith(
          title: _titleController.text,
          description: _descriptionController.text,
          categoryId: _selectedCategory,
          subcategoryId: _selectedSubcategory,
          keywords: List.from(_selectedKeywords),
          restrictedToRoles: List.from(_selectedRoles),
          content: List<Map<String, dynamic>>.from(rawContent as List),
          attachments: List.from(_attachments),
        );
      } else {
        // Reset fields if editing is cancelled without saving
        _initializeFields();
      }
    });
  }

  void _handleCancel() async {
    if (await _onWillPop()) {
      _toggleEditing();
    }
  }

  Widget _buildTextFields(Map<String, String> categoryNames) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _isEditing
              ? TextField(
                  controller: _titleController,
                  style: GoogleFonts.getFont('Roboto', fontSize: 24),
                  decoration: const InputDecoration(
                    labelText: "Title",
                    border: OutlineInputBorder(),
                  ),
                )
              : Text(
                  _titleController.text,
                  style: GoogleFonts.getFont('Roboto',
                      fontSize: 28, fontWeight: FontWeight.bold),
                ),
          const SizedBox(height: 8),
          _isEditing
              ? TextField(
                  controller: _descriptionController,
                  style: GoogleFonts.getFont('Lato', fontSize: 16),
                  decoration: const InputDecoration(
                    labelText: "Description",
                    border: OutlineInputBorder(),
                  ),
                )
              : SelectableText(
                  _descriptionController.text,
                  style: GoogleFonts.getFont('Lato',
                      fontSize: 16,
                      fontStyle: FontStyle.italic,
                      color: Colors.grey.shade700),
                ),
          const SizedBox(height: 12),
          if (_isEditing) ...[
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: "Category",
                      border: OutlineInputBorder(),
                    ),
                    items: _allCategories
                        .map((cat) => DropdownMenuItem<String>(
                              value: cat["id"] as String,
                              child: Text(cat["name"] as String),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedCategory = value),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedSubcategory,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: "Subcategory",
                      border: OutlineInputBorder(),
                    ),
                    items: _allSubcategories
                        .map((sub) => DropdownMenuItem(
                              value: sub,
                              child: Text(sub),
                            ))
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedSubcategory = value),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Keywords input
            Text("Keywords", style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _selectedKeywords
                  .map((kw) => InputChip(
                        label: Text(kw),
                        onDeleted: () =>
                            setState(() => _selectedKeywords.remove(kw)),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _keywordController,
              focusNode: _keywordFocus,
              decoration: InputDecoration(
                labelText: "Add Keyword",
                suffixIcon: IconButton(
                  icon: const Icon(Icons.add),
                  onPressed: () {
                    final value = _keywordController.text.trim();
                    if (value.isNotEmpty &&
                        !_selectedKeywords.contains(value)) {
                      setState(() {
                        _selectedKeywords.add(value);
                        _keywordController.clear();
                      });
                    }
                  },
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (value) {
                if (value.isNotEmpty && !_selectedKeywords.contains(value)) {
                  setState(() {
                    _selectedKeywords.add(value.trim());
                    _keywordController.clear();
                  });
                }
              },
            ),

            const SizedBox(height: 12),

            const SizedBox(height: 12),
            Text("Expiration Date (Optional)",
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _expirationDate == null
                        ? "No expiration set"
                        : DateFormat.yMMMd().format(_expirationDate!),
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _expirationDate ?? DateTime.now(),
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 365)),
                      lastDate:
                          DateTime.now().add(const Duration(days: 365 * 5)),
                    );
                    if (picked != null) {
                      setState(() => _expirationDate = picked);
                    }
                  },
                  child: const Text("Choose"),
                ),
                if (_expirationDate != null)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: "Clear",
                    onPressed: () => setState(() => _expirationDate = null),
                  ),
              ],
            ),

            // Role Restrictions
            Text("Role Restrictions",
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: null,
              hint: const Text("Add Role Restriction"),
              items: _allRoles
                  .map((role) =>
                      DropdownMenuItem(value: role, child: Text(role)))
                  .toList(),
              onChanged: (value) {
                if (value != null && !_selectedRoles.contains(value)) {
                  setState(() => _selectedRoles.add(value));
                }
              },
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _selectedRoles
                  .map((role) => InputChip(
                        label: Text(role),
                        onDeleted: () => setState(() {
                          _selectedRoles.remove(role);
                        }),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 12),
            Text('Attachments', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _attachments
                  .map((att) => Chip(
                        label: Text(att['name'] ?? 'file'),
                        onDeleted: () =>
                            setState(() => _attachments.remove(att)),
                      ))
                  .toList(),
            ),
            TextButton.icon(
              onPressed: _addAttachment,
              icon: const Icon(Icons.attach_file),
              label: const Text('Add Attachment'),
            ),
          ] else ...[
            // Read-only category path & keywords
            const SizedBox(height: 4),
            Text(
              [
                if (_selectedCategory != null && _selectedCategory!.isNotEmpty)
                  categoryNames[_selectedCategory!] ?? "Uncategorized",
                if (_selectedSubcategory != null &&
                    _selectedSubcategory!.isNotEmpty)
                  _selectedSubcategory!,
                if (widget.article.subSubcategoryId != null &&
                    widget.article.subSubcategoryId!.isNotEmpty)
                  widget.article.subSubcategoryId!,
              ].join(' > '),
              style: GoogleFonts.getFont('Roboto Condensed',
                  fontSize: 12, color: Colors.blueGrey.shade500),
            ),
            if (_selectedKeywords.isNotEmpty) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _selectedKeywords
                    .map((kw) => Chip(
                          label: Text(kw,
                              style: GoogleFonts.getFont('Lato', fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Colors.blueGrey.shade50,
                        ))
                    .toList(),
              ),
            ],
            if (_attachments.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _attachments
                    .map(
                      (att) => GestureDetector(
                        onTap: () => _openAttachment(att),
                        child: _attachmentPreview(att),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildEditor() {
    return _isEditing ? _buildQuillEditor() : _buildSelectablePreview();
  }

  Widget _buildQuillEditor() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CustomQuillToolbar(controller: widget.quillController),
        const SizedBox(height: 12),
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CourtneyQuillEditor(
              controller: widget.quillController,
              focusNode: _editorFocusNode,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectablePreview() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: CourtneyQuillViewer(
          controller: widget.quillController,
        ),
      ),
    );
  }

  Widget _attachmentPreview(Map<String, String> att) {
    final name = att['name'] ?? '';
    final url = att['url'] ?? '';
    final lower = name.toLowerCase();
    if (lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: CachedNetworkImage(
            imageUrl: url, width: 80, height: 80, fit: BoxFit.cover),
      );
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: Colors.blueGrey.shade50,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.insert_drive_file, size: 40),
          SizedBox(
            width: 80,
            child: Text(
              name,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _openAttachment(Map<String, String> att) {
    final url = att['url'];
    final name = att['name'] ?? 'file';
    if (url == null || url.isEmpty) return;

    final uri = Uri.parse(url);
    final path = uri.path.toLowerCase();

    // Check image type
    final isImage = path.endsWith('.png') ||
        path.endsWith('.jpg') ||
        path.endsWith('.jpeg') ||
        path.endsWith('.gif');

    // Compact dialog for PDFs and other files
    if (!isImage) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text("Download $name?"),
          content: const Text("Would you like to download this file?"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            TextButton.icon(
              icon: const Icon(Icons.download),
              label: const Text("Download"),
              onPressed: () {
                Navigator.pop(context);
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              },
            ),
          ],
        ),
      );

      return;
    }

    // Large dialog for image preview
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.white,
        child: SizedBox(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.8,
          child: Column(
            children: [
              Expanded(
                child: InteractiveViewer(
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    loadingBuilder: (ctx, child, prog) => prog == null
                        ? child
                        : const Center(child: CircularProgressIndicator()),
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.broken_image, size: 50),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  icon: const Icon(Icons.download),
                  label: const Text('Download'),
                  onPressed: () => launchUrl(
                    Uri.parse(url),
                    mode: LaunchMode.externalApplication,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addAttachment() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result != null && result.files.single.bytes != null) {
      final file = result.files.single;
      final String mimeType = _getMimeType(file.name);
      final SettableMetadata metadata = SettableMetadata(contentType: mimeType);
      final ref =
          FirebaseStorage.instance.ref('help_article_attachments/${file.name}');
      await ref.putData(file.bytes!, metadata);
      final url = await ref.getDownloadURL();
      setState(() {
        _attachments.add({'name': file.name, 'url': url});
      });
    }
  }

  Future<void> _saveArticle() async {
    final content = List<Map<String, dynamic>>.from(
      jsonDecode(jsonEncode(widget.quillController.document.toDelta())),
    );

    await FirebaseFirestore.instance
        .collection("businesses/courthouse_club_fitness/help_articles")
        .doc(widget.article.id)
        .update({
      "title": _titleController.text.trim(),
      "description": _descriptionController.text.trim(),
      "categoryId": _selectedCategory,
      "subcategoryId": _selectedSubcategory,
      "keywords": _selectedKeywords,
      "restrictedToRoles": _selectedRoles,
      "content": content,
      "attachments": _attachments,
      "updatedAt": Timestamp.now(),
      "expirationDate":
          _expirationDate != null ? Timestamp.fromDate(_expirationDate!) : null,
    });

    setState(() {
      _isEditing = false;
      _originalArticleState = null; // Clear original state after saving
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Article saved successfully!',
            style: GoogleFonts.getFont('Lato')),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _confirmDeleteArticle() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Article"),
        content: const Text(
            "Are you sure you'd like to delete this article? This action cannot be undone."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel")),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection("businesses/courthouse_club_fitness/help_articles")
          .doc(widget.article.id)
          .delete();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Article deleted")),
      );
      ref.invalidate(viewedArticlesProvider);
      widget.onBack(); // Return to main screen
    }
  }
}

String _getMimeType(String fileName) {
  final ext = fileName.split('.').last.toLowerCase();
  switch (ext) {
    case 'pdf':
      return 'application/pdf';
    case 'doc':
      return 'application/msword';
    case 'docx':
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    case 'xls':
      return 'application/vnd.ms-excel';
    case 'xlsx':
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    case 'ppt':
      return 'application/vnd.ms-powerpoint';
    case 'pptx':
      return 'application/vnd.openxmlformats-officedocument.presentationml.presentation';
    case 'txt':
      return 'text/plain';
    case 'csv':
      return 'text/csv';
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'gif':
      return 'image/gif';
    case 'mp3':
      return 'audio/mpeg';
    case 'wav':
      return 'audio/wav';
    case 'm4a':
      return 'audio/mp4';
    default:
      return 'application/octet-stream'; // Generic binary file
  }
}
