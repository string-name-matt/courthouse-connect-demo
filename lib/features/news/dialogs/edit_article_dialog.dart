import 'dart:convert';
import 'dart:typed_data';

import 'package:another_flushbar/flushbar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_extensions/flutter_quill_extensions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:multi_select_flutter/dialog/multi_select_dialog_field.dart';
import 'package:multi_select_flutter/util/multi_select_item.dart';
import 'package:uuid/uuid.dart';

import '../../../shared/widgets/overlay_drawer.dart';
import '../../../shared/widgets/quill/custom_quill_toolbar.dart';
import '../../../utils/safe_set_state.dart';
import '../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../models/article_model.dart';
import '../providers/article_provider.dart';
import '../services/ai_image_service.dart';
import '../utils/article_utils.dart';
import '../widgets/add_article_widgets/article_media_section.dart';
import '../widgets/add_article_widgets/article_targeting_card.dart';

Future<Uint8List?> pickImageBytes() async {
  final picker = ImagePicker();
  final picked = await picker.pickImage(source: ImageSource.gallery);
  if (picked == null) return null;

  if (kIsWeb) {
    return await picked.readAsBytes(); // Web-safe
  } else {
    return await picked.readAsBytes(); // Mobile-safe
  }
}

Future<DateTime?> pickDateTime(BuildContext context) async {
  final pickedDate = await showDatePicker(
    context: context,
    initialDate: DateTime.now(),
    firstDate: DateTime.now(),
    lastDate: DateTime.now().add(const Duration(days: 365)),
  );
  if (pickedDate != null) {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (pickedTime != null) {
      return DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    }
  }
  return null;
}

class EditArticleDialog extends ConsumerStatefulWidget {
  final Article article;

  const EditArticleDialog({Key? key, required this.article}) : super(key: key);

  @override
  _EditArticleDialogState createState() => _EditArticleDialogState();
}

class _EditArticleDialogState extends ConsumerState<EditArticleDialog> with SafeState {
  final _formKey = GlobalKey<FormState>();
  late final quill.QuillController _quillController;
  late final FocusNode _editorFocusNode;

  // Article fields
  late String _title;
  late String _description;
  late List<String> _selectedTargets;
  late bool _isPinned;
  late DateTime? _startDateTime;
  late DateTime? _endDateTime;

  // Target audience options
  final List<String> _specialTargets = ["All", "Instructors"];
  List<String> _allJobTitles = [];

  // Current or old media
  late bool _isVideo;
  String? _oldMediaUrl;
  String? _oldThumbnailUrl;
  String? _selectedClub;
  String? _prefillImageUrl;

  bool _isLoading = false;
  bool _isGeneratingImage = false;

  // Newly chosen media/thumbnail
  Uint8List? _mediaData;
  Uint8List? _thumbnailData;
  String? _newMediaUrl;
  String? _newThumbnailUrl;
  String? _mediaFileName;
  
  // Attachments
  final List<Map<String, dynamic>> _attachments = [];
  List<ArticleAttachment> _existingAttachments = [];
  
  // Flushbar for notifications
  Flushbar? _flushbar;
  
  // Notification settings
  bool _sendTestNotification = false;
  bool _sendNotification = false;
  bool _sendPushNotification = false;
  
  // Recurring article fields
  late bool _isRecurring;
  late String _recurringType; // 'weekly', 'monthly', 'yearly'
  late int _recurringInterval; // every X weeks/months/years
  String? _recurringDayOfWeek; // for weekly
  int? _recurringDayOfMonth; // for monthly (1-31)
  String? _recurringWeekOfMonth; // for monthly ('first', 'second', etc.)
  DateTime? _recurringEndDate;
  
  // Active duration fields
  late bool _hasActiveDuration;
  late String _durationType; // 'same_day', 'until_weekday', 'days_duration'
  late int _durationDays;
  String? _durationEndWeekday; // weekday to end on

  @override
  void initState() {
    super.initState();
    _title = widget.article.title;
    _startDateTime = widget.article.startDateTime;
    _endDateTime = widget.article.endDateTime;
    _isPinned = widget.article.isPinned;
    _selectedClub = widget.article.club;
    final user = ref.read(userDataProvider).asData?.value;

    // Initialize target audience
    _selectedTargets = [];
    if (widget.article.targetJobTitles.isEmpty &&
        !widget.article.targetInstructors) {
      _selectedTargets.add("All");
    } else {
      if (widget.article.targetInstructors) {
        _selectedTargets.add("Instructors");
      }
      _selectedTargets.addAll(widget.article.targetJobTitles);
    }

    _isVideo = widget.article.videoUrl?.isNotEmpty ?? false;
    _oldMediaUrl = _isVideo ? widget.article.videoUrl : widget.article.imageUrl;
    _oldThumbnailUrl = widget.article.thumbnailUrl;
    _prefillImageUrl = _isVideo ? null : widget.article.imageUrl;
    
    // Initialize existing attachments
    _existingAttachments = List.from(widget.article.attachments ?? []);
    
    // Initialize recurring fields
    _isRecurring = widget.article.isRecurring;
    _recurringType = widget.article.recurringType ?? 'monthly';
    _recurringInterval = widget.article.recurringInterval ?? 1;
    _recurringDayOfWeek = widget.article.recurringDayOfWeek;
    _recurringDayOfMonth = widget.article.recurringDayOfMonth;
    _recurringWeekOfMonth = widget.article.recurringWeekOfMonth;
    _recurringEndDate = widget.article.recurringEndDate;
    _hasActiveDuration = widget.article.hasActiveDuration;
    _durationType = widget.article.durationType ?? 'same_day';
    _durationDays = widget.article.durationDays ?? 1;
    _durationEndWeekday = widget.article.durationEndWeekday;

    /// Initialize QuillController with the article description
    final initialDelta =
        jsonDecode(widget.article.description) as List<dynamic>;
    _quillController = quill.QuillController(
      document: quill.Document.fromJson(initialDelta),
      // Use fromJson instead of fromDelta
      selection: const TextSelection.collapsed(offset: 0),
    );
    _editorFocusNode = FocusNode();

    _fetchJobTitles();
  }

  Future<void> _fetchJobTitles() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('jobTitles')
          .get();

      final List<String> jobTitles = snapshot.docs
          .map((doc) => doc.data()['name'] as String?)
          .where((jobTitle) => jobTitle != null && jobTitle.isNotEmpty)
          .map((jobTitle) => jobTitle!)
          .toSet()
          .toList();

      setState(() {
        _allJobTitles = jobTitles;
      });
    } catch (e) {
      print("Error fetching job titles: $e");
    }
  }

  Future<void> _pickDateTime({
    required DateTime? initialDateTime,
    required Function(DateTime) onConfirm,
  }) async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDateTime ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (pickedDate != null) {
      final pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initialDateTime ?? DateTime.now()),
      );
      if (pickedTime != null) {
        onConfirm(DateTime(
          pickedDate.year,
          pickedDate.month,
          pickedDate.day,
          pickedTime.hour,
          pickedTime.minute,
        ));
      }
    }
  }

  Future<void> _pickThumbnail() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result != null && result.files.single.bytes != null) {
      setState(() {
        _thumbnailData = result.files.single.bytes!;
      });
    }
  }

  Future<void> _pickMedia() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.media,
      withData: true,
    );
    if (result != null && result.files.single.bytes != null) {
      final name = result.files.single.name.toLowerCase();
      final bytes = result.files.single.bytes!;

      setState(() {
        _mediaData = bytes;
        _thumbnailData = null;
        _isVideo = name.endsWith('.mp4') || name.endsWith('.mov');
      });

      if (_isVideo) {
        final shouldPickThumbnail = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Thumbnail Required'),
            content: const Text(
              'You selected a video. A thumbnail is required.\n\nPick a thumbnail image now?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey,
                ),
                child: const Text('Pick Thumbnail'),
              ),
            ],
          ),
        );

        if (shouldPickThumbnail == true) {
          await _pickThumbnail();
        }
      }
    }
  }

  Future<void> _uploadMedia() async {
    if (_mediaData == null) return;

    setState(() => _isLoading = true);
    try {
      final storageRef = FirebaseStorage.instance.ref();
      final fileId = const Uuid().v4();
      final path = _isVideo
          ? 'article_videos/$fileId.mp4'
          : 'article_images/$fileId.jpg';
      final fileRef = storageRef.child(path);

      await fileRef.putData(_mediaData!);
      final downloadUrl = await fileRef.getDownloadURL();
      setState(() => _newMediaUrl = downloadUrl);
    } catch (e) {
      debugPrint('Error uploading new media: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading new media: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _uploadThumbnail() async {
    if (!_isVideo || _thumbnailData == null) return;

    setState(() => _isLoading = true);
    try {
      final storageRef = FirebaseStorage.instance.ref();
      final fileId = const Uuid().v4();
      final fileRef = storageRef.child('article_thumbnails/$fileId.jpg');

      await fileRef.putData(_thumbnailData!);
      final downloadUrl = await fileRef.getDownloadURL();
      setState(() => _newThumbnailUrl = downloadUrl);
    } catch (e) {
      debugPrint('Error uploading new thumbnail: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading new thumbnail: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _archiveArticle() async {
    try {
      final articleRepo = ref.read(articleRepositoryProvider);

      final updateData = {
        'endDateTime': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      };

      await articleRepo.updateArticle(widget.article.id, updateData);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Article archived successfully!')),
      );

      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Error archiving article: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error archiving article: $e')),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isVideo &&
        ((_oldThumbnailUrl == null || _oldThumbnailUrl!.isEmpty) &&
            _thumbnailData == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Video requires a thumbnail!')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_mediaData != null) await _uploadMedia();
      if (_thumbnailData != null) await _uploadThumbnail();

      // Upload new attachments to Firebase Storage
      final uploadedAttachments = <ArticleAttachment>[];
      for (final attachment in _attachments) {
        final fileName = 'article_attachments/${DateTime.now().millisecondsSinceEpoch}_${attachment['name']}';
        final storageRef = FirebaseStorage.instance.ref().child(fileName);
        
        await storageRef.putData(
          attachment['data'] as Uint8List,
          SettableMetadata(contentType: _getContentType(attachment['type'])),
        );
        
        final downloadUrl = await storageRef.getDownloadURL();
        
        uploadedAttachments.add(ArticleAttachment(
          name: attachment['name'],
          url: downloadUrl,
          type: attachment['type'],
          sizeBytes: attachment['size'],
        ));
      }

      // Combine existing and new attachments
      final allAttachments = [..._existingAttachments, ...uploadedAttachments];

      final quillDelta = _quillController.document.toDelta();
      final quillJson = jsonEncode(quillDelta.toJson());

      // Determine the final media URLs
      String finalImageUrl = '';
      String finalVideoUrl = '';
      String finalThumbnailUrl = '';
      
      if (_isVideo) {
        finalVideoUrl = _newMediaUrl ?? _oldMediaUrl ?? '';
        finalThumbnailUrl = _newThumbnailUrl ?? _oldThumbnailUrl ?? '';
      } else {
        finalImageUrl = _prefillImageUrl ?? _newMediaUrl ?? _oldMediaUrl ?? '';
      }

      final updateData = {
        'title': _title,
        'description': quillJson,
        'club': _selectedClub,
        'startDateTime':
            _startDateTime != null ? Timestamp.fromDate(_startDateTime!) : null,
        'endDateTime':
            _endDateTime != null ? Timestamp.fromDate(_endDateTime!) : null,
        'imageUrl': finalImageUrl,
        'videoUrl': finalVideoUrl,
        'thumbnailUrl': finalThumbnailUrl,
        'targetJobTitles': _selectedTargets.contains("All")
            ? []
            : _selectedTargets
                .where((target) => !_specialTargets.contains(target))
                .toList(),
        'targetInstructors': _selectedTargets.contains("Instructors"),
        'isPinned': _isPinned,
        'attachments': allAttachments.map((a) => a.toJson()).toList(),
        'updatedAt': Timestamp.now(),
        // Recurring fields
        'isRecurring': _isRecurring,
        'recurringType': _isRecurring ? _recurringType : null,
        'recurringInterval': _isRecurring ? _recurringInterval : null,
        'recurringDayOfWeek': _isRecurring ? _recurringDayOfWeek : null,
        'recurringDayOfMonth': _isRecurring ? _recurringDayOfMonth : null,
        'recurringWeekOfMonth': _isRecurring ? _recurringWeekOfMonth : null,
        'recurringEndDate':
            _isRecurring && _recurringEndDate != null
                ? Timestamp.fromDate(_recurringEndDate!)
                : null,
        // Duration fields
        'hasActiveDuration': _isRecurring ? _hasActiveDuration : false,
        'durationType': _isRecurring && _hasActiveDuration ? _durationType : null,
        'durationDays': _isRecurring && _hasActiveDuration ? _durationDays : null,
        'durationEndWeekday': _isRecurring && _hasActiveDuration ? _durationEndWeekday : null,
      };

      final articleRepo = ref.read(articleRepositoryProvider);
      await articleRepo.updateArticle(widget.article.id, updateData);

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Article updated successfully!')),
      );
    } catch (e) {
      debugPrint('Error updating article: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating article: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteArticle() async {
    await deleteArticle(context, ref, widget.article);
    Navigator.of(context).pop();
  }

  void _showFlushbar(String message, {int duration = 0, bool isSuccess = false}) {
    _flushbar?.dismiss();
    final avatar = isSuccess
        ? 'assets/images/courtney_solution.png'
        : 'assets/images/courtney_question.png';
    _flushbar = Flushbar(
      messageText: Text(message, style: const TextStyle(color: Colors.white)),
      duration: duration > 0 ? Duration(seconds: duration) : null,
      margin: const EdgeInsets.all(12),
      borderRadius: BorderRadius.circular(8),
      backgroundColor: isSuccess ? Colors.green.shade600 : Colors.blueGrey.shade700,
      flushbarPosition: FlushbarPosition.BOTTOM,
      icon: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Image.asset(
          avatar,
          width: 40,
          height: 40,
          filterQuality: FilterQuality.high,
        ),
      ),
      leftBarIndicatorColor: isSuccess ? Colors.green : Colors.blueGrey,
    )..show(context);
  }

  void _dismissFlushbar() {
    _flushbar?.dismiss();
    _flushbar = null;
  }

  Future<void> _addAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'xlsx', 'xls', 'csv', 'docx', 'doc', 'txt'],
      withData: true,
    );

    if (result != null && result.files.isNotEmpty) {
      final file = result.files.single;
      final fileData = file.bytes;
      final fileName = file.name;
      final fileSize = file.size;

      if (fileData != null) {
        setState(() {
          _attachments.add({
            'name': fileName,
            'data': fileData,
            'size': fileSize,
            'type': fileName.split('.').last.toLowerCase(),
          });
        });
        
        _showFlushbar("✅ File attached: $fileName", duration: 3, isSuccess: true);
      }
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      _attachments.removeAt(index);
    });
  }

  void _removeExistingAttachment(int index) {
    setState(() {
      _existingAttachments.removeAt(index);
    });
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  IconData _getFileIcon(String type) {
    switch (type) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'xlsx':
      case 'xls':
        return Icons.table_chart;
      case 'csv':
        return Icons.grid_on;
      case 'docx':
      case 'doc':
        return Icons.description;
      case 'txt':
        return Icons.article;
      default:
        return Icons.attach_file;
    }
  }

  String _getContentType(String fileType) {
    switch (fileType.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'xlsx':
      case 'xls':
        return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
      case 'csv':
        return 'text/csv';
      case 'docx':
        return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
      case 'doc':
        return 'application/msword';
      case 'txt':
        return 'text/plain';
      default:
        return 'application/octet-stream';
    }
  }

  Future<void> _pickMediaFromDevice() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.media,
      withData: true,
    );
    if (result != null && result.files.single.bytes != null) {
      final name = result.files.single.name.toLowerCase();
      final bytes = result.files.single.bytes!;

      setState(() {
        _mediaData = bytes;
        _mediaFileName = result.files.single.name;
        _thumbnailData = null;
        _isVideo = name.endsWith('.mp4') || name.endsWith('.mov');
        _prefillImageUrl = null; // Clear any existing prefill URL
      });

      if (_isVideo) {
        final shouldPickThumbnail = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Thumbnail Required'),
            content: const Text(
              'You selected a video. A thumbnail is required.\n\nPick a thumbnail image now?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey,
                ),
                child: const Text('Pick Thumbnail'),
              ),
            ],
          ),
        );

        if (shouldPickThumbnail == true) {
          await _pickThumbnail();
        }
      }
    }
  }

  Widget _buildJobTitleDropdown() {
    final user = ref.read(userDataProvider).asData?.value;
    final List<MultiSelectItem<String>> _items = [
      ..._specialTargets
          .map((target) => MultiSelectItem<String>(target, target)),
      ..._allJobTitles
          .map((jobTitle) => MultiSelectItem<String>(jobTitle, jobTitle)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (user!.isAdmin) ...[
          Text(
            "Select Club (Optional)",
            style: GoogleFonts.roboto(
              fontSize: 16,
              color: Colors.blueGrey[800],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _selectedClub,
            decoration: InputDecoration(
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text("General (No Club)")),
              DropdownMenuItem(value: "All Clubs", child: Text("All Clubs")),
              DropdownMenuItem(value: "Keizer", child: Text("Keizer")),
              DropdownMenuItem(value: "Lancaster", child: Text("Lancaster")),
              DropdownMenuItem(value: "South", child: Text("South")),
              DropdownMenuItem(value: "West Salem", child: Text("West Salem")),
              DropdownMenuItem(
                  value: "Battle Creek", child: Text("Battle Creek")),
            ],
            onChanged: (value) {
              setState(() {
                _selectedClub = value;
              });
            },
          ),
          const SizedBox(height: 16),
        ] else ...[
          Text(
            "Posting to: ${user.club} Club",
            style: GoogleFonts.roboto(
              fontSize: 16,
              color: Colors.blueGrey[800],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
        ],
        Text(
          "Target Audience (Optional)",
          style: GoogleFonts.roboto(
            fontSize: 16,
            color: Colors.blueGrey[800],
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        MultiSelectDialogField(
          items: _items,
          initialValue: _selectedTargets,
          title: Text(
            "Select Target Audience",
            style:
                GoogleFonts.roboto(fontSize: 16, color: Colors.blueGrey[800]),
          ),
          buttonText: Text(
            "Select Targets",
            style:
                GoogleFonts.roboto(fontSize: 14, color: Colors.blueGrey[700]),
          ),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blueGrey[200]!),
            borderRadius: BorderRadius.circular(8),
          ),
          dialogHeight: 400,
          dialogWidth: 450,
          onConfirm: (List<String> selected) {
            setState(() {
              if (selected.contains("All") &&
                  !_selectedTargets.contains("All")) {
                _selectedTargets = ["All"];
              } else if (selected.isNotEmpty &&
                  _selectedTargets.contains("All")) {
                _selectedTargets =
                    selected.where((item) => item != "All").toList();
              } else {
                _selectedTargets = selected;
              }
            });
          },
        ),
      ],
    );
  }

  @override
  void dispose() {
    _flushbar?.dismiss();
    _quillController.dispose();
    _editorFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userDataProvider).asData?.value;
    final boxConstraints = isMobile(context)
        ? const BoxConstraints(maxWidth: 650, maxHeight: 750)
        : isChromebook(context)
            ? const BoxConstraints(maxWidth: 650, maxHeight: 800)
            : const BoxConstraints(maxWidth: 800, maxHeight: 1000);

    return Dialog(
      insetAnimationDuration: const Duration(milliseconds: 300),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      elevation: 8.0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        constraints: boxConstraints,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.blueGrey[50]!, Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 5,
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Edit Article',
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w900,
                      color: Colors.blueGrey[900],
                      fontSize: 28,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.blueGrey),
                    onPressed: () {
                      closeOverlayDrawer();
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Content Sections
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Media Section with enhanced features
                            if (_isGeneratingImage)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: Container(
                                  height: 180,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    color: Colors.grey.shade200,
                                  ),
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                              )
                            else if (_mediaData != null && !_isVideo)
                              _buildMediaPreview()
                            else if (_mediaData != null && _isVideo)
                              _buildVideoPreview()
                            else
                              // Always show the ArticleMediaSection - it handles existing images too
                              Column(
                                children: [
                                  // Show existing image preview if available
                                  if (_prefillImageUrl != null)
                                    _buildPrefillImagePreview(),
                                  // Always show the media section for interaction options
                                  ArticleMediaSection(
                                    mediaData: _mediaData,
                                    mediaFileName: _mediaFileName,
                                    isVideo: _isVideo,
                                    thumbnailData: _thumbnailData,
                                    getTitle: () => _title,
                                    getDescription: () => _quillController.document.toPlainText(),
                                    onMediaPicked: (bytes, fileName, isVideo) {
                                      safeSet(() {
                                        _mediaData = bytes;
                                        _mediaFileName = fileName;
                                        _isVideo = isVideo;
                                        _thumbnailData = null;
                                        _prefillImageUrl = null; // Clear existing image when new media is picked
                                      });
                                    },
                                    onThumbnailPicked: (thumbnail) {
                                      if (!mounted) return;
                                      setState(() => _thumbnailData = thumbnail);
                                    },
                                    onLibraryImageSelected: (imageUrl) {
                                      safeSet(() {
                                        _prefillImageUrl = imageUrl;
                                        _mediaData = null;
                                        _isVideo = false;
                                      });
                                      _showFlushbar("✅ Image selected from library!",
                                          duration: 3, isSuccess: true);
                                    },
                                    onGenerateImageTap: () async {
                                      _showFlushbar("🎨 Generating article image...");
                                      final apiKey = dotenv.env['OPENAI_API_KEY'] ?? '';

                                      final url = await AiImageService().generateAndStoreImage(
                                        apiKey: apiKey,
                                        club: _selectedClub ?? "Unknown",
                                        room: '',
                                        issue: '',
                                      );

                                      if (!mounted) return;
                                      if (url != null) {
                                        safeSet(() => _prefillImageUrl = url);
                                        _showFlushbar("✅ Image generated successfully!",
                                            duration: 3, isSuccess: true);
                                      } else {
                                        _showFlushbar("❌ Failed to generate image",
                                            duration: 4);
                                      }
                                    },
                                  ),
                                ],
                              ),

                            const SizedBox(height: 24),
                            // Content Section
                            _buildContentSection(),
                            const SizedBox(height: 24),
                            // Attachments Section
                            _buildAttachmentsSection(),
                            const SizedBox(height: 24),
                            // Targeting Section
                            ArticleTargetingCard(
                              selectedTargets: _selectedTargets,
                              allJobTitles: _allJobTitles,
                              specialTargets: _specialTargets,
                              selectedClub: _selectedClub,
                              onClubChanged: (club) => safeSet(() => _selectedClub = club),
                              onTargetsChanged: (targets) => safeSet(() => _selectedTargets = targets),
                            ),
                            const SizedBox(height: 24),
                            // Recurring Article Section
                            _buildRecurringSection(),
                            const SizedBox(height: 24),
                            // Scheduling and Options Section
                            _buildSchedulingSection(),
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Action Buttons
              _buildActionButtons(),
            ],
          ),
        ),
      ),
    );
  }
  
  DateTime? _calculateNextOccurrence(DateTime baseDate) {
    if (!_isRecurring) return null;
    
    switch (_recurringType) {
      case 'weekly':
        // Find the next occurrence of the specified day of week
        final targetWeekday = _getWeekdayNumber(_recurringDayOfWeek!);
        final daysUntilNext = (targetWeekday - baseDate.weekday + 7) % 7;
        final nextDate = baseDate.add(Duration(days: daysUntilNext == 0 ? 7 : daysUntilNext));
        return nextDate;
        
      case 'monthly':
        if (_recurringWeekOfMonth != null && _recurringDayOfWeek != null) {
          // First Friday, Second Tuesday, etc.
          return _calculateMonthlyByWeek(baseDate);
        } else if (_recurringDayOfMonth != null) {
          // Specific day of month
          return _calculateMonthlyByDay(baseDate);
        }
        break;
        
      case 'yearly':
        // Same date next year
        return DateTime(
          baseDate.year + _recurringInterval,
          baseDate.month,
          baseDate.day,
          baseDate.hour,
          baseDate.minute,
        );
    }
    return null;
  }
  
  int _getWeekdayNumber(String dayName) {
    switch (dayName.toLowerCase()) {
      case 'monday': return 1;
      case 'tuesday': return 2;
      case 'wednesday': return 3;
      case 'thursday': return 4;
      case 'friday': return 5;
      case 'saturday': return 6;
      case 'sunday': return 7;
      default: return 1;
    }
  }
  
  DateTime? _calculateMonthlyByWeek(DateTime baseDate) {
    final targetWeekday = _getWeekdayNumber(_recurringDayOfWeek!);
    final weekOrder = _getWeekOrder(_recurringWeekOfMonth!);
    
    // Start with next month
    final nextMonth = DateTime(baseDate.year, baseDate.month + _recurringInterval, 1);
    
    if (weekOrder == 5) { // "last"
      // Find last occurrence of weekday in month
      final lastDayOfMonth = DateTime(nextMonth.year, nextMonth.month + 1, 0);
      final lastWeekday = lastDayOfMonth.weekday;
      final daysBack = (lastWeekday - targetWeekday + 7) % 7;
      return DateTime(
        lastDayOfMonth.year,
        lastDayOfMonth.month,
        lastDayOfMonth.day - daysBack,
        baseDate.hour,
        baseDate.minute,
      );
    } else {
      // Find Nth occurrence of weekday in month
      final firstWeekday = nextMonth.weekday;
      final daysToFirst = (targetWeekday - firstWeekday + 7) % 7;
      final firstOccurrence = nextMonth.add(Duration(days: daysToFirst));
      final nthOccurrence = firstOccurrence.add(Duration(days: (weekOrder - 1) * 7));
      
      return DateTime(
        nthOccurrence.year,
        nthOccurrence.month,
        nthOccurrence.day,
        baseDate.hour,
        baseDate.minute,
      );
    }
  }
  
  DateTime? _calculateMonthlyByDay(DateTime baseDate) {
    final nextMonth = baseDate.month + _recurringInterval > 12
        ? DateTime(baseDate.year + 1, baseDate.month + _recurringInterval - 12, _recurringDayOfMonth!)
        : DateTime(baseDate.year, baseDate.month + _recurringInterval, _recurringDayOfMonth!);
    
    return DateTime(
      nextMonth.year,
      nextMonth.month,
      _recurringDayOfMonth!,
      baseDate.hour,
      baseDate.minute,
    );
  }
  
  int _getWeekOrder(String weekName) {
    switch (weekName.toLowerCase()) {
      case 'first': return 1;
      case 'second': return 2;
      case 'third': return 3;
      case 'fourth': return 4;
      case 'last': return 5;
      default: return 1;
    }
  }
  
  String _generateRecurringDescription() {
    if (!_isRecurring || _startDateTime == null) return '';
    
    final nextOccurrence = _calculateNextOccurrence(_startDateTime!);
    
    switch (_recurringType) {
      case 'weekly':
        final day = _recurringDayOfWeek ?? 'Monday';
        final interval = _recurringInterval == 1 ? '' : 'every $_recurringInterval ';
        return 'This article will be posted ${interval}weekly on ${day.toLowerCase()}s${nextOccurrence != null ? ". Next: ${DateFormat('MM/dd/yyyy').format(nextOccurrence)}" : ""}';
        
      case 'monthly':
        if (_recurringWeekOfMonth != null && _recurringDayOfWeek != null) {
          final week = _recurringWeekOfMonth;
          final day = _recurringDayOfWeek!;
          final interval = _recurringInterval == 1 ? '' : 'every $_recurringInterval ';
          return 'This article will be posted ${interval}monthly on the $week ${day.toLowerCase()}${nextOccurrence != null ? ". Next: ${DateFormat('MM/dd/yyyy').format(nextOccurrence)}" : ""}';
        } else if (_recurringDayOfMonth != null) {
          final dayNum = _recurringDayOfMonth!;
          final interval = _recurringInterval == 1 ? '' : 'every $_recurringInterval ';
          final suffix = _getOrdinalSuffix(dayNum);
          return 'This article will be posted ${interval}monthly on the $dayNum$suffix${nextOccurrence != null ? ". Next: ${DateFormat('MM/dd/yyyy').format(nextOccurrence)}" : ""}';
        }
        break;
        
      case 'yearly':
        final interval = _recurringInterval == 1 ? '' : 'every $_recurringInterval ';
        return 'This article will be posted ${interval}yearly${nextOccurrence != null ? ". Next: ${DateFormat('MM/dd/yyyy').format(nextOccurrence)}" : ""}';
    }
    return 'Recurring article configured';
  }
  
  String _getOrdinalSuffix(int number) {
    if (number >= 11 && number <= 13) return 'th';
    switch (number % 10) {
      case 1: return 'st';
      case 2: return 'nd';
      case 3: return 'rd';
      default: return 'th';
    }
  }
  
  String _generateDurationDescription() {
    if (!_hasActiveDuration) return 'Article will only be active on the recurring date';
    
    switch (_durationType) {
      case 'same_day':
        return 'Article will only be active on the recurring date';
      case 'until_weekday':
        if (_durationEndWeekday != null) {
          return 'Article will be active from the recurring date until end of ${_durationEndWeekday!.substring(0, 1).toUpperCase()}${_durationEndWeekday!.substring(1)}';
        }
        return 'Please select an end weekday';
      case 'days_duration':
        return 'Article will be active for $_durationDays day${_durationDays == 1 ? '' : 's'} starting from the recurring date';
      default:
        return 'Article duration configured';
    }
  }

  Widget _buildPrefillImagePreview() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 500),
        opacity: 1.0,
        curve: Curves.easeIn,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Current Article Image",
              style: GoogleFonts.roboto(
                fontSize: 16,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Stack(
              alignment: Alignment.topRight,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    key: ValueKey(_prefillImageUrl),
                    imageUrl: _prefillImageUrl!,
                    fit: BoxFit.cover,
                    height: 180,
                    width: double.infinity,
                    placeholder: (context, url) =>
                        Container(
                          height: 180,
                          color: Colors.grey[300],
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                    errorWidget: (context, url, error) =>
                        Container(
                          height: 180,
                          color: Colors.grey[300],
                          child: const Center(
                            child: Icon(Icons.broken_image, size: 48, color: Colors.grey),
                          ),
                        ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.redAccent),
                  tooltip: "Remove Current Image",
                  onPressed: () => setState(() => _prefillImageUrl = null),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaPreview() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              _mediaData!,
              fit: BoxFit.fitWidth,
              height: 300,
              width: 400,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.redAccent),
            tooltip: "Remove Image",
            onPressed: () => setState(() {
              _mediaData = null;
              _mediaFileName = null;
              _isVideo = false;
              _thumbnailData = null;
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPreview() {
    return StatefulBuilder(
      builder: (context, setLocal) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [
                  Container(
                    height: 180,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade400),
                    ),
                    child: const Center(
                      child: Text(
                        '🎥 Video selected',
                        style: TextStyle(fontSize: 16, color: Colors.black87),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.redAccent),
                    tooltip: "Remove Video",
                    onPressed: () => safeSet(() {
                      _mediaData = null;
                      _mediaFileName = null;
                      _isVideo = false;
                      _thumbnailData = null;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text("Cover Image",
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              if (_thumbnailData != null)
                Stack(
                  alignment: Alignment.topRight,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.memory(
                        _thumbnailData!,
                        fit: BoxFit.cover,
                        height: 180,
                        width: double.infinity,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.redAccent),
                      onPressed: () => setLocal(() {
                        _thumbnailData = null;
                      }),
                    ),
                  ],
                )
              else
                ElevatedButton.icon(
                  onPressed: () async {
                    final bytes = await pickImageBytes();
                    if (bytes != null) {
                      setLocal(() {
                        _thumbnailData = bytes;
                      });
                    }
                  },
                  icon: const Icon(Icons.image),
                  label: const Text("Choose Cover Image"),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContentSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.0),
      ),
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
              key: _formKey,
              child: TextFormField(
                initialValue: _title,
                decoration: InputDecoration(
                  labelText: 'Title',
                  labelStyle: TextStyle(color: Colors.blueGrey[700]),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                ),
                validator: (val) => val == null || val.isEmpty
                    ? 'Please enter a title'
                    : null,
                onChanged: (val) => _title = val,
              ),
            ),
            const SizedBox(height: 20),
            if (!_isLoading)
              CustomQuillToolbar(controller: _quillController),
            const SizedBox(height: 12),
            Container(
              height: 300,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.blueGrey[200]!),
                borderRadius: BorderRadius.circular(8),
              ),
              child: quill.QuillEditor(
                controller: _quillController,
                focusNode: _editorFocusNode,
                scrollController: ScrollController(),
                config: quill.QuillEditorConfig(
                  padding: const EdgeInsets.all(10),
                  autoFocus: false,
                  expands: false,
                  showCursor: true,
                  enableInteractiveSelection: true,
                  enableSelectionToolbar: true,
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

  Widget _buildAttachmentsSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.attach_file, color: Colors.blueGrey[700]),
                const SizedBox(width: 8),
                Text(
                  'Attachments',
                  style: GoogleFonts.roboto(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.blueGrey[800],
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _addAttachment,
                  icon: const Icon(Icons.add),
                  label: const Text('Add File'),
                ),
              ],
            ),
            if (_existingAttachments.isEmpty && _attachments.isEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: Text(
                    'No attachments added yet.\nClick "Add File" to attach documents, spreadsheets, or reports.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                ),
              )
            else
              Column(
                children: [
                  // Existing attachments
                  if (_existingAttachments.isNotEmpty)
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _existingAttachments.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final attachment = _existingAttachments[index];
                        return _buildAttachmentTile(
                          name: attachment.name,
                          type: attachment.type,
                          size: attachment.sizeBytes,
                          isExisting: true,
                          onRemove: () => _removeExistingAttachment(index),
                        );
                      },
                    ),
                  // New attachments
                  if (_attachments.isNotEmpty)
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _attachments.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final attachment = _attachments[index];
                        return _buildAttachmentTile(
                          name: attachment['name'],
                          type: attachment['type'],
                          size: attachment['size'],
                          isExisting: false,
                          onRemove: () => _removeAttachment(index),
                        );
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentTile({
    required String name,
    required String type,
    required int size,
    required bool isExisting,
    required VoidCallback onRemove,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isExisting ? Colors.blue[50] : Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isExisting ? Colors.blue[200]! : Colors.grey[300]!,
        ),
      ),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            _getFileIcon(type),
            color: Colors.blueGrey[600],
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isExisting)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue[100],
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Existing',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.blue[800],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                Text(
                  _formatFileSize(size),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: const Icon(
              Icons.delete_outline,
              color: Colors.redAccent,
            ),
            tooltip: 'Remove attachment',
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringSection() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.repeat, color: Colors.blueGrey[700]),
                const SizedBox(width: 8),
                Text(
                  'Recurring Article',
                  style: GoogleFonts.roboto(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.blueGrey[800],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(
                  value: _isRecurring,
                  onChanged: (value) => setState(() => _isRecurring = value ?? false),
                ),
                Expanded(
                  child: Text(
                    'Make this article recurring',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: Colors.blueGrey[800],
                    ),
                  ),
                ),
              ],
            ),
            if (_isRecurring) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _recurringType,
                      decoration: InputDecoration(
                        labelText: 'Recurring Type',
                        labelStyle: TextStyle(color: Colors.blueGrey[700]),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                        DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
                        DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _recurringType = value!;
                          // Reset fields when type changes
                          _recurringDayOfWeek = null;
                          _recurringDayOfMonth = null;
                          _recurringWeekOfMonth = null;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 100,
                    child: TextFormField(
                      initialValue: _recurringInterval.toString(),
                      decoration: InputDecoration(
                        labelText: 'Every',
                        labelStyle: TextStyle(color: Colors.blueGrey[700]),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      ),
                      keyboardType: TextInputType.number,
                      onChanged: (value) {
                        _recurringInterval = int.tryParse(value) ?? 1;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_recurringType.substring(0, _recurringType.length - 2)}${_recurringInterval == 1 ? '' : 's'}',
                    style: TextStyle(color: Colors.blueGrey[700]),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Weekly options
              if (_recurringType == 'weekly')
                DropdownButtonFormField<String>(
                  value: _recurringDayOfWeek,
                  decoration: InputDecoration(
                    labelText: 'Day of Week',
                    labelStyle: TextStyle(color: Colors.blueGrey[700]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'monday', child: Text('Monday')),
                    DropdownMenuItem(value: 'tuesday', child: Text('Tuesday')),
                    DropdownMenuItem(value: 'wednesday', child: Text('Wednesday')),
                    DropdownMenuItem(value: 'thursday', child: Text('Thursday')),
                    DropdownMenuItem(value: 'friday', child: Text('Friday')),
                    DropdownMenuItem(value: 'saturday', child: Text('Saturday')),
                    DropdownMenuItem(value: 'sunday', child: Text('Sunday')),
                  ],
                  onChanged: (value) => setState(() => _recurringDayOfWeek = value),
                ),
              // Monthly options
              if (_recurringType == 'monthly') ...[
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _recurringWeekOfMonth,
                        decoration: InputDecoration(
                          labelText: 'Week of Month (Optional)',
                          labelStyle: TextStyle(color: Colors.blueGrey[700]),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        ),
                        items: const [
                          DropdownMenuItem(value: null, child: Text('None')),
                          DropdownMenuItem(value: 'first', child: Text('First')),
                          DropdownMenuItem(value: 'second', child: Text('Second')),
                          DropdownMenuItem(value: 'third', child: Text('Third')),
                          DropdownMenuItem(value: 'fourth', child: Text('Fourth')),
                          DropdownMenuItem(value: 'last', child: Text('Last')),
                        ],
                        onChanged: (value) => setState(() => _recurringWeekOfMonth = value),
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (_recurringWeekOfMonth != null)
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _recurringDayOfWeek,
                          decoration: InputDecoration(
                            labelText: 'Day of Week',
                            labelStyle: TextStyle(color: Colors.blueGrey[700]),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'monday', child: Text('Monday')),
                            DropdownMenuItem(value: 'tuesday', child: Text('Tuesday')),
                            DropdownMenuItem(value: 'wednesday', child: Text('Wednesday')),
                            DropdownMenuItem(value: 'thursday', child: Text('Thursday')),
                            DropdownMenuItem(value: 'friday', child: Text('Friday')),
                            DropdownMenuItem(value: 'saturday', child: Text('Saturday')),
                            DropdownMenuItem(value: 'sunday', child: Text('Sunday')),
                          ],
                          onChanged: (value) => setState(() => _recurringDayOfWeek = value),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_recurringWeekOfMonth == null)
                  TextFormField(
                    initialValue: _recurringDayOfMonth?.toString() ?? '',
                    decoration: InputDecoration(
                      labelText: 'Day of Month (1-31)',
                      labelStyle: TextStyle(color: Colors.blueGrey[700]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      helperText: 'Leave empty to use current day',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      _recurringDayOfMonth = int.tryParse(value);
                    },
                  ),
              ],
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _recurringEndDate != null
                      ? 'End Date: ${DateFormat('MM/dd/yyyy').format(_recurringEndDate!)}'
                      : 'Set End Date (Optional)',
                  style: GoogleFonts.roboto(fontSize: 14),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_recurringEndDate != null)
                      IconButton(
                        icon: const Icon(Icons.clear, size: 20),
                        onPressed: () => setState(() => _recurringEndDate = null),
                        tooltip: 'Clear end date',
                      ),
                    const Icon(Icons.calendar_today),
                  ],
                ),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _recurringEndDate ?? DateTime.now().add(const Duration(days: 365)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                  );
                  if (date != null) {
                    setState(() => _recurringEndDate = date);
                  }
                },
              ),
              if (_startDateTime != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recurring Preview:',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue[800],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _generateRecurringDescription(),
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.blue[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              
              // Active Duration Section
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 16),
              Row(
                children: [
                  Checkbox(
                    value: _hasActiveDuration,
                    onChanged: (value) => setState(() => _hasActiveDuration = value ?? false),
                  ),
                  Expanded(
                    child: Text(
                      'Set active duration (article stays live for a period)',
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                  ),
                ],
              ),
              if (_hasActiveDuration) ...[
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _durationType,
                  decoration: InputDecoration(
                    labelText: 'Duration Type',
                    labelStyle: TextStyle(color: Colors.blueGrey[700]),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'same_day', child: Text('Same day only')),
                    DropdownMenuItem(value: 'until_weekday', child: Text('Until specific weekday')),
                    DropdownMenuItem(value: 'days_duration', child: Text('Number of days')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _durationType = value!;
                      // Reset dependent fields
                      _durationEndWeekday = null;
                    });
                  },
                ),
                const SizedBox(height: 16),
                if (_durationType == 'until_weekday')
                  DropdownButtonFormField<String>(
                    value: _durationEndWeekday,
                    decoration: InputDecoration(
                      labelText: 'Active Until',
                      labelStyle: TextStyle(color: Colors.blueGrey[700]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      helperText: 'Article will be active until end of this weekday',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'monday', child: Text('End of Monday')),
                      DropdownMenuItem(value: 'tuesday', child: Text('End of Tuesday')),
                      DropdownMenuItem(value: 'wednesday', child: Text('End of Wednesday')),
                      DropdownMenuItem(value: 'thursday', child: Text('End of Thursday')),
                      DropdownMenuItem(value: 'friday', child: Text('End of Friday')),
                      DropdownMenuItem(value: 'saturday', child: Text('End of Saturday')),
                      DropdownMenuItem(value: 'sunday', child: Text('End of Sunday')),
                    ],
                    onChanged: (value) => setState(() => _durationEndWeekday = value),
                  )
                else if (_durationType == 'days_duration')
                  TextFormField(
                    initialValue: _durationDays.toString(),
                    decoration: InputDecoration(
                      labelText: 'Number of Days Active',
                      labelStyle: TextStyle(color: Colors.blueGrey[700]),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                      helperText: 'Article will be active for this many days',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (value) {
                      _durationDays = int.tryParse(value) ?? 1;
                    },
                  ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green[200]!),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Duration Preview:',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.green[800],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _generateDurationDescription(),
                        style: GoogleFonts.roboto(
                          fontSize: 13,
                          color: Colors.green[700],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSchedulingSection() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Scheduling & Options',
              style: GoogleFonts.roboto(
                fontSize: 18,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      _startDateTime != null
                          ? 'Start: ${DateFormat('MM/dd/yyyy hh:mm a').format(_startDateTime!)}'
                          : 'Set Start Date & Time',
                      style: GoogleFonts.roboto(fontSize: 14),
                    ),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () => _pickDateTime(
                      initialDateTime: _startDateTime,
                      onConfirm: (dateTime) => setState(
                          () => _startDateTime = dateTime),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      _endDateTime != null
                          ? 'End: ${DateFormat('MM/dd/yyyy hh:mm a').format(_endDateTime!)}'
                          : 'Set End Date & Time',
                      style: GoogleFonts.roboto(fontSize: 14),
                    ),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () => _pickDateTime(
                      initialDateTime: _endDateTime,
                      onConfirm: (dateTime) => setState(
                          () => _endDateTime = dateTime),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(
                  value: _isPinned,
                  onChanged: (value) {
                    setState(() {
                      _isPinned = value ?? false;
                    });
                  },
                ),
                Text(
                  'Pin Article (Always show first for duration)',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    color: Colors.blueGrey[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Notification settings
            Row(
              children: [
                Checkbox(
                  value: _sendNotification,
                  onChanged: (value) => setState(() => _sendNotification = value ?? false),
                ),
                Expanded(
                  child: Text(
                    'Send notification when updated',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: Colors.blueGrey[800],
                    ),
                  ),
                ),
              ],
            ),
            if (_sendNotification) ...[
              Row(
                children: [
                  const SizedBox(width: 24),
                  Checkbox(
                    value: _sendPushNotification,
                    onChanged: (value) => setState(() => _sendPushNotification = value ?? false),
                  ),
                  Expanded(
                    child: Text(
                      'Send push notification',
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        color: Colors.blueGrey[700],
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const SizedBox(width: 24),
                  Checkbox(
                    value: _sendTestNotification,
                    onChanged: (value) => setState(() => _sendTestNotification = value ?? false),
                  ),
                  Expanded(
                    child: Text(
                      'Send test notification to me',
                      style: GoogleFonts.roboto(
                        fontSize: 13,
                        color: Colors.blueGrey[700],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            ElevatedButton(
              onPressed: _isLoading ? null : _deleteArticle,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0)),
                elevation: 4,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      'Delete',
                      style: GoogleFonts.roboto(fontSize: 16),
                    ),
            ),
            const SizedBox(width: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _archiveArticle,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0)),
                elevation: 4,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      'Archive',
                      style: GoogleFonts.roboto(fontSize: 16),
                    ),
            ),
          ],
        ),
        Row(
          children: [
            OutlinedButton(
              onPressed: () {
                closeOverlayDrawer();
                Navigator.of(context).pop();
              },
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.blueGrey[400]!),
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0)),
              ),
              child: Text(
                'Cancel',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  color: Colors.blueGrey[700],
                ),
              ),
            ),
            const SizedBox(width: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueGrey[800],
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0)),
                elevation: 4,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      'Save',
                      style: GoogleFonts.roboto(fontSize: 16),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}
