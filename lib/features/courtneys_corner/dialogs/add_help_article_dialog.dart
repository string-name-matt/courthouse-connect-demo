// 📄 add_help_article_dialog.dart
import 'package:ch_connect/features/courtneys_corner/dialogs/steps/add_help_article_footer.dart';
import 'package:ch_connect/features/courtneys_corner/dialogs/steps/add_help_article_step1.dart';
import 'package:ch_connect/features/courtneys_corner/dialogs/steps/add_help_article_step2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../utils/utils.dart';
import '../controllers/article_form_controller.dart';
import '../providers/help_article_provider.dart';
import '../providers/help_category_provider.dart';
import '../services/add_help_article_service.dart';
import '../services/article_ai_service.dart';
import 'components/add_help_article_header.dart';

class AddHelpArticleDialog extends ConsumerStatefulWidget {
  const AddHelpArticleDialog({super.key});

  @override
  ConsumerState<AddHelpArticleDialog> createState() =>
      _AddHelpArticleDialogState();
}

class _AddHelpArticleDialogState extends ConsumerState<AddHelpArticleDialog> {
  final PageController _pageController = PageController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _newCategoryController = TextEditingController();
  final TextEditingController _newSubcategoryController =
      TextEditingController();
  final TextEditingController _newSubSubcategoryController =
      TextEditingController();
  final quill.QuillController _quillController = quill.QuillController.basic();
  final FocusNode _quillFocusNode = FocusNode();

  bool _isAddingNewCategory = false;
  bool _isAddingNewSubcategory = false;
  final bool _isAddingNewSubSubcategory = false;
  String? _selectedCategory;
  String? _selectedSubcategory;

  late final ArticleFormController _formController;

  final List<String> _selectedJobTitles = [];
  final List<String> _selectedKeywords = [];
  String? _selectedSubSubcategory;
  DateTime? _expirationDate;
  final List<Map<String, String>> _attachments = [];

  int _currentStep = 0;
  bool _isSaving = false;

  late ArticleAIService _articleAIService;

  @override
  void initState() {
    super.initState();
    _articleAIService = ArticleAIService(context: context);
    _formController = ArticleFormController(context: context);
    _formController.fetchKeywords().then((_) => setState(() {}));
    _formController.fetchJobTitles().then((_) => setState(() {}));
    _articleAIService = ArticleAIService(context: context);
  }

  @override
  void dispose() {
    _pageController.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    _newCategoryController.dispose();
    _newSubcategoryController.dispose();
    _quillFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mobile = isMobile(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Card(
        elevation: 5,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: mobile
              ? MediaQuery.of(context).size.width * 0.9
              : (isTablet(context)
                  ? MediaQuery.of(context).size.width * 0.6
                  : 800), // Fixed width for desktop
          height: mobile
              ? MediaQuery.of(context).size.height * 0.85
              : (isTablet(context)
                  ? MediaQuery.of(context).size.height * 0.75
                  : MediaQuery.of(context).size.height * 0.7), // Adjusted height
          child: Column(
            children: [
              // Header
              AddHelpArticleHeader(
                onClose: () => Navigator.pop(context),
              ),

              const Divider(height: 1),
              // Steps
              Padding(
                padding: const EdgeInsets.all(16.0), // Increased padding
                child: Text(
                  "Step ${_currentStep + 1} of 2",
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    _buildStep1(mobile),
                    _buildStep2(mobile),
                  ],
                ),
              ),
              _buildFooter(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveArticle() async {
    if (_isSaving) return; // Prevent double-clicks
    
    setState(() {
      _isSaving = true;
    });
    
    try {
      final String newCategoryId = await AddHelpArticleService.saveArticle(
        title: _titleController.text,
        description: _descriptionController.text,
        selectedCategory: _selectedCategory,
        selectedSubcategory: _selectedSubcategory,
        selectedSubSubcategory: _selectedSubSubcategory,
        newCategoryName: _newCategoryController.text,
        newSubcategoryName: _newSubcategoryController.text,
        newSubSubcategoryName: _newSubSubcategoryController.text,
        isAddingNewCategory: _isAddingNewCategory,
        isAddingNewSubcategory: _isAddingNewSubcategory,
        isAddingNewSubSubcategory: _isAddingNewSubSubcategory,
        selectedKeywords: _selectedKeywords,
        selectedRoles: [],
        selectedJobTitles: _selectedJobTitles,
        expirationDate: _expirationDate,
        quillController: _quillController,
        attachments: _attachments,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Article saved successfully!")),
        );
        // Invalidate providers to refresh category and article lists
        ref.invalidate(helpCategoriesStreamProvider);
        ref.invalidate(helpArticlesStreamProvider);

        setState(() {
          _selectedCategory = newCategoryId;
          _isAddingNewCategory = false;
          _isAddingNewSubcategory = false; // Also reset subcategory flag
          _newCategoryController.clear(); // Clear new category text field
          _newSubcategoryController.clear(); // Clear new subcategory text field
          _isSaving = false;
        });

        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving article: $e")),
        );
      }
    }
  }

  Widget _buildStep1(bool mobile) {
    return AddHelpArticleStep1(
      titleController: _titleController,
      descriptionController: _descriptionController,
      newCategoryController: _newCategoryController,
      newSubcategoryController: _newSubcategoryController,
      keywords: _formController.keywords,
      selectedKeywords: _selectedKeywords,
      jobTitles: _formController.jobTitles,
      selectedJobTitles: _selectedJobTitles,
      selectedCategory: _selectedCategory,
      selectedSubcategory: _selectedSubcategory,
      isAddingNewCategory: _isAddingNewCategory,
      isAddingNewSubcategory: _isAddingNewSubcategory,
      onCategoryChanged: (value) => setState(() => _selectedCategory = value),
      onSubcategoryChanged: (value) =>
          setState(() => _selectedSubcategory = value),
      onAddKeyword: (keyword) => setState(() => _selectedKeywords.add(keyword)),
      onRemoveKeyword: (keyword) =>
          setState(() => _selectedKeywords.remove(keyword)),
      onAddJobTitle: (title) => setState(() => _selectedJobTitles.add(title)),
      onRemoveJobTitle: (title) =>
          setState(() => _selectedJobTitles.remove(title)),
      onToggleAddNewCategory: () => setState(() {
        _isAddingNewCategory = true;
        _selectedCategory = null;
      }),
      onToggleAddNewSubcategory: () => setState(() {
        _isAddingNewSubcategory = true;
        _selectedSubcategory = null;
      }),
      expirationDate: _expirationDate,
      onExpirationDateChanged: (date) => setState(() => _expirationDate = date),
      attachments: _attachments,
      onAddAttachment: _addAttachment,
      onRemoveAttachment: (att) => setState(() => _attachments.remove(att)),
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

  Widget _buildStep2(bool mobile) {
    return AddHelpArticleStep2(
      quillController: _quillController,
      quillFocusNode: _quillFocusNode,
    );
  }

  Widget _buildFooter() {
    return AddHelpArticleFooter(
      currentStep: _currentStep,
      onNextStep: _nextStep,
      onPreviousStep: _previousStep,
      onSave: _saveArticle,
      isSaving: _isSaving,
    );
  }

  void _nextStep() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    setState(() {
      _currentStep++;
      if (_currentStep == 1) {
        _quillFocusNode.requestFocus();
      }
    });
  }

  void _previousStep() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    setState(() => _currentStep--);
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