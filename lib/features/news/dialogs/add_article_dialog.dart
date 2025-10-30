import 'package:another_flushbar/flushbar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:file_picker/file_picker.dart';

import '../../../shared/widgets/overlay_drawer.dart';
import '../../../utils/safe_set_state.dart';
import '../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';
import '../../club_news/widget/request_preview_card.dart';
import '../providers/article_provider.dart';
import '../services/ai_image_service.dart';
import '../utils/article_utils.dart';
import '../widgets/add_article_widgets/article_action_buttons.dart';
import '../widgets/add_article_widgets/article_content_section.dart';
import '../widgets/add_article_widgets/article_media_section.dart';
import '../widgets/add_article_widgets/article_schedule_section.dart';
import '../widgets/add_article_widgets/article_targeting_card.dart';
import 'add_article_submit_helper.dart';

class AddArticleDialog extends ConsumerStatefulWidget {
  final String? prefillTitle;
  final String? prefillDescription;
  final Map<String, dynamic>? requestData;
  final bool showPreview;
  final String? selectedClub;
  final String? prefillClub;
  final bool shouldGenerateImage;
  final String? prefillImageUrl;
  final Future<String?>? generateImageFuture;
  final VoidCallback? onImageDone;
  final String newsSection; // 'important' or 'club'

  const AddArticleDialog({
    super.key,
    this.prefillTitle,
    this.prefillDescription,
    this.requestData,
    this.showPreview = false,
    this.selectedClub,
    this.prefillClub,
    this.shouldGenerateImage = false,
    this.prefillImageUrl,
    this.generateImageFuture,
    this.onImageDone,
    this.newsSection = 'important',
  });

  @override
  _AddArticleDialogState createState() => _AddArticleDialogState();
}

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

class _AddArticleDialogState extends ConsumerState<AddArticleDialog>
    with SafeState {
  bool _isGeneratingImage = false;
  final _formKey = GlobalKey<FormState>();
  late final quill.QuillController _quillController;
  late final FocusNode _editorFocusNode;
  List<String> _selectedTargets = ["All"];
  final List<String> _specialTargets = ["All", "Instructors"];
  List<String> _allJobTitles = [];
  Flushbar? _flushbar;
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  bool get _hasUnsavedChanges {
    final hasTitle = _titleController.text.trim().isNotEmpty;
    final hasDescription = _descriptionController.text.trim().isNotEmpty;
    final hasContent =
        _quillController.document.toPlainText().trim().isNotEmpty;
    final hasMedia = _mediaData != null || _prefillImageUrl != null;
    return hasTitle || hasDescription || hasContent || hasMedia || _isRecurring;
  }

  String _postType = 'Post Now';
  DateTime? _startDateTime;
  DateTime? _endDateTime;
  String _title = '';
  String? _selectedClub;
  bool _isLoading = false;
  bool _isPinned = false;

  Uint8List? _mediaData;
  bool _isVideo = false;
  String? _mediaFileName;
  String? _prefillImageUrl;

  Uint8List? _thumbnailData;
  bool _sendTestNotification = false;
  bool _sendNotification = true;
  bool _sendPushNotification = false;
  late final String Function() getTitleController;

  final List<Map<String, dynamic>> _attachments = [];
  
  // Recurring article fields
  bool _isRecurring = false;
  String _recurringType = 'monthly'; // 'weekly', 'monthly', 'yearly'
  int _recurringInterval = 1; // every X weeks/months/years
  String? _recurringDayOfWeek; // for weekly
  int? _recurringDayOfMonth; // for monthly (1-31)
  String? _recurringWeekOfMonth; // for monthly ('first', 'second', etc.)
  DateTime? _recurringEndDate;
  
  // Active duration fields
  bool _hasActiveDuration = false;
  String _durationType = 'same_day'; // 'same_day', 'until_weekday', 'days_duration'
  int _durationDays = 1;
  String? _durationEndWeekday; // weekday to end on

  Map<String, dynamic>? get _requestData => widget.requestData;

  String? normalizeClubName(String? raw) {
    if (raw == null) return null;
    final normalized = raw.trim().toLowerCase();
    if (normalized.contains('keizer')) return 'Keizer';
    if (normalized.contains('lancaster')) return 'Lancaster';
    if (normalized.contains('south')) return 'South';
    if (normalized.contains('west salem')) return 'West Salem';
    if (normalized.contains('battle creek')) return 'Battle Creek';
    return null;
  }

  @override
  void initState() {
    super.initState();
    _prefillImageUrl = widget.prefillImageUrl;

    _titleController = TextEditingController(text: widget.prefillTitle ?? '');
    _descriptionController =
        TextEditingController(text: widget.prefillDescription ?? '');

    _titleController.addListener(() => setState(() {}));
    _descriptionController.addListener(() => setState(() {}));

    _quillController = quill.QuillController(
      document: quill.Document(),
      selection: const TextSelection.collapsed(offset: 0),
    );

    if (widget.prefillDescription?.isNotEmpty == true) {
      final cleaned =
          widget.prefillDescription!.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
      _quillController.document.insert(0, cleaned);
    }

    _editorFocusNode = FocusNode();
    _fetchJobTitles();

    final user = ref.read(userDataProvider).asData?.value;
    _selectedClub = normalizeClubName(widget.prefillClub) ??
        (user?.isAdmin == true
          ? (widget.newsSection == 'club' ? 'All Clubs' : null)  // Default to 'All Clubs' for club news section
          : user?.club);
  }

  @override
  void dispose() {
    _flushbar?.dismiss();
    _quillController.dispose();
    _editorFocusNode.dispose();
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _fetchJobTitles() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('jobTitles')
          .get();
      final jobTitles = snapshot.docs
          .map((doc) => doc.data()['name'] as String?)
          .where((title) => title != null && title.isNotEmpty)
          .cast<String>()
          .toSet()
          .toList();
      safeSet(() => _allJobTitles = jobTitles);
    } catch (e) {
      if (kDebugMode) print("Error fetching job titles: $e");
    }
  }

  Future<void> _submit() async {
    final user = ref.read(userDataProvider).asData?.value;
    await handleSubmit(
      context: context,
      ref: ref,
      formKey: _formKey,
      mediaData: _mediaData,
      isVideo: _isVideo,
      thumbnailData: _thumbnailData,
      postType: _postType,
      startDateTime: _startDateTime,
      endDateTime: _endDateTime,
      title: _title,
      selectedClub: _selectedClub,
      selectedTargets: _selectedTargets,
      specialTargets: _specialTargets,
      isPinned: _isPinned,
      quillController: _quillController,
      sendNotification: _sendNotification,
      sendPushNotification: _sendPushNotification,
      sendTestNotification: _sendTestNotification,
      setLoading: (value) => safeSet(() => _isLoading = value),
      prefillImageUrl: _prefillImageUrl,
      notificationSent: false,
      attachments: _attachments,
      // Recurring fields
      isRecurring: _isRecurring,
      recurringType: _isRecurring ? _recurringType : null,
      recurringInterval: _isRecurring ? _recurringInterval : null,
      recurringDayOfWeek: _isRecurring ? _recurringDayOfWeek : null,
      recurringDayOfMonth: _isRecurring ? _recurringDayOfMonth : null,
      recurringWeekOfMonth: _isRecurring ? _recurringWeekOfMonth : null,
      recurringEndDate: _isRecurring ? _recurringEndDate : null,
      // Duration fields
      hasActiveDuration: _isRecurring ? _hasActiveDuration : false,
      durationType: _isRecurring && _hasActiveDuration ? _durationType : null,
      durationDays: _isRecurring && _hasActiveDuration ? _durationDays : null,
      durationEndWeekday: _isRecurring && _hasActiveDuration ? _durationEndWeekday : null,
    );

    // 👇 Invalidate the correct article provider
    if (user?.isAdmin == true) {
      ref.invalidate(scheduledArticlesProvider);
    } else {
      ref.invalidate(clubScheduledArticlesProvider(user?.club));
    }
  }

  void _showFlushbar(String message,
      {int duration = 0, bool isSuccess = false}) {
    _flushbar?.dismiss();
    final avatar = isSuccess
        ? 'assets/images/courtney_solution.png'
        : 'assets/images/courtney_question.png';
    _flushbar = Flushbar(
      messageText: Text(message, style: const TextStyle(color: Colors.white)),
      duration: duration > 0 ? Duration(seconds: duration) : null,
      margin: const EdgeInsets.all(12),
      borderRadius: BorderRadius.circular(8),
      backgroundColor:
          isSuccess ? Colors.green.shade600 : Colors.blueGrey.shade700,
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

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userDataProvider).asData?.value;
    final isClubDirector =
        (user?.jobTitle ?? '').toLowerCase() == 'club director';
    final boxConstraints = isMobile(context)
        ? const BoxConstraints(maxWidth: 650, maxHeight: 750)
        : isChromebook(context)
            ? const BoxConstraints(maxWidth: 650, maxHeight: 800)
            : const BoxConstraints(maxWidth: 750, maxHeight: 1000);

    return WillPopScope(
        onWillPop: () async {
          if (_hasUnsavedChanges) {
            final discard = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text("Discard Changes?"),
                content: const Text(
                  "You have unsaved changes. Are you sure you want to close this article? Your progress will be lost.",
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text("Cancel"),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                    ),
                    child: const Text("Discard",
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
            if (discard != true) return false;
          }
          closeOverlayDrawer();
          return true;
        },
        child: Dialog(
            insetAnimationDuration: const Duration(milliseconds: 300),
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
            elevation: 8.0,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.0)),
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                constraints: boxConstraints,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Colors.blueGrey[50]!, Colors.white],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(16.0),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        spreadRadius: 5,
                        blurRadius: 10,
                        offset: const Offset(0, 4)),
                  ],
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.showPreview && _requestData != null)
                        Container(
                          width: 350,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: const BorderRadius.horizontal(
                                left: Radius.circular(16)),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 12,
                                  offset: const Offset(1, 0))
                            ],
                          ),
                          child: RequestPreviewCard(request: _requestData!),
                        ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Add Article',
                                      style: GoogleFonts.roboto(
                                          fontWeight: FontWeight.w900,
                                          color: Colors.blueGrey[900],
                                          fontSize: 28)),
                                  IconButton(
                                    icon: const Icon(Icons.close,
                                        color: Colors.blueGrey),
                                    onPressed: () async {
                                      if (_hasUnsavedChanges) {
                                        final discard = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text(
                                              "Discard Changes?",
                                            ),
                                            content: const Text(
                                              "You have unsaved changes. Are you sure you want to close this article? Your progress will be lost.",
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () =>
                                                    Navigator.of(context)
                                                        .pop(false),
                                                child: const Text("Cancel"),
                                              ),
                                              ElevatedButton(
                                                onPressed: () =>
                                                    Navigator.of(context)
                                                        .pop(true),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      Colors.redAccent,
                                                ),
                                                child: const Text(
                                                  "Discard",
                                                  style: TextStyle(
                                                      color: Colors.white),
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (discard != true) return;
                                      }
                                      closeOverlayDrawer();
                                      Navigator.of(context).pop();
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Expanded(
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: SingleChildScrollView(
                                        padding:
                                            const EdgeInsets.only(bottom: 24),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            if (_isGeneratingImage)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 16),
                                                child: Shimmer.fromColors(
                                                  baseColor:
                                                      Colors.grey.shade300,
                                                  highlightColor:
                                                      Colors.grey.shade100,
                                                  child: Container(
                                                    height: 180,
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              )
                                            else if (_prefillImageUrl != null &&
                                                _mediaData == null)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 16),
                                                child: AnimatedOpacity(
                                                  duration: const Duration(
                                                      milliseconds: 500),
                                                  opacity: 1.0,
                                                  curve: Curves.easeIn,
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text("Preview Image",
                                                          style:
                                                              Theme.of(context)
                                                                  .textTheme
                                                                  .titleMedium),
                                                      const SizedBox(height: 8),
                                                      Stack(
                                                        alignment:
                                                            Alignment.topRight,
                                                        children: [
                                                          ClipRRect(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                                        12),
                                                            child:
                                                                CachedNetworkImage(
                                                              key: ValueKey(
                                                                  _prefillImageUrl),
                                                              imageUrl:
                                                                  _prefillImageUrl!,
                                                              fit: BoxFit.cover,
                                                              height: 180,
                                                              width: double
                                                                  .infinity,
                                                              placeholder: (context,
                                                                      url) =>
                                                                  const LinearProgressIndicator(
                                                                      minHeight:
                                                                          4),
                                                              errorWidget: (context,
                                                                      url,
                                                                      error) =>
                                                                  const Icon(
                                                                      Icons
                                                                          .broken_image,
                                                                      size: 48),
                                                            ),
                                                          ),
                                                          IconButton(
                                                            icon: const Icon(
                                                                Icons.close,
                                                                color: Colors
                                                                    .redAccent),
                                                            tooltip:
                                                                "Remove Image",
                                                            onPressed: () =>
                                                                setState(() =>
                                                                    _prefillImageUrl =
                                                                        null),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),

                                            // 👇 Show preview if a user has manually uploaded an image
                                            if (_mediaData != null && !_isVideo)
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 16),
                                                child: Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                      child: Image.memory(
                                                        _mediaData!,
                                                        fit: BoxFit.fitWidth,
                                                        height: 300,
                                                        width: 400,
                                                      ),
                                                    ),
                                                    IconButton(
                                                      icon: const Icon(
                                                          Icons.close,
                                                          color:
                                                              Colors.redAccent),
                                                      tooltip: "Remove Image",
                                                      onPressed: () =>
                                                          setState(() {
                                                        _mediaData = null;
                                                        _mediaFileName = null;
                                                        _isVideo = false;
                                                        _thumbnailData = null;
                                                      }),
                                                    ),
                                                  ],
                                                ),
                                              ),

                                            // 👇 Show placeholder for video uploads
                                            if (_mediaData != null && _isVideo)
                                              StatefulBuilder(
                                                builder: (context, setLocal) {
                                                  return Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            bottom: 24),
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .stretch,
                                                      children: [
                                                        Stack(
                                                          alignment: Alignment
                                                              .topRight,
                                                          children: [
                                                            Container(
                                                              height: 180,
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: Colors
                                                                    .grey[200],
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            12),
                                                                border: Border.all(
                                                                    color: Colors
                                                                        .grey
                                                                        .shade400),
                                                              ),
                                                              child:
                                                                  const Center(
                                                                child: Text(
                                                                  '🎥 Video selected',
                                                                  style: TextStyle(
                                                                      fontSize:
                                                                          16,
                                                                      color: Colors
                                                                          .black87),
                                                                ),
                                                              ),
                                                            ),
                                                            IconButton(
                                                              icon: const Icon(
                                                                  Icons.close,
                                                                  color: Colors
                                                                      .redAccent),
                                                              tooltip:
                                                                  "Remove Video",
                                                              onPressed: () =>
                                                                  safeSet(() {
                                                                _mediaData =
                                                                    null;
                                                                _mediaFileName =
                                                                    null;
                                                                _isVideo =
                                                                    false;
                                                                _thumbnailData =
                                                                    null;
                                                              }),
                                                            ),
                                                          ],
                                                        ),
                                                        const SizedBox(
                                                            height: 16),
                                                        Text("Cover Image",
                                                            style: Theme.of(
                                                                    context)
                                                                .textTheme
                                                                .titleMedium),
                                                        const SizedBox(
                                                            height: 8),
                                                        if (_thumbnailData !=
                                                            null)
                                                          Stack(
                                                            alignment: Alignment
                                                                .topRight,
                                                            children: [
                                                              ClipRRect(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            12),
                                                                child: Image
                                                                    .memory(
                                                                  _thumbnailData!,
                                                                  fit: BoxFit
                                                                      .cover,
                                                                  height: 180,
                                                                  width: double
                                                                      .infinity,
                                                                ),
                                                              ),
                                                              IconButton(
                                                                icon: const Icon(
                                                                    Icons.close,
                                                                    color: Colors
                                                                        .redAccent),
                                                                onPressed: () =>
                                                                    setLocal(
                                                                        () {
                                                                  _thumbnailData =
                                                                      null;
                                                                }),
                                                              ),
                                                            ],
                                                          )
                                                        else
                                                          ElevatedButton.icon(
                                                            onPressed:
                                                                () async {
                                                              final bytes =
                                                                  await pickImageBytes();
                                                              if (bytes !=
                                                                  null) {
                                                                setLocal(() {
                                                                  _thumbnailData =
                                                                      bytes;
                                                                });
                                                              }
                                                            },
                                                            icon: const Icon(
                                                                Icons.image),
                                                            label: const Text(
                                                                "Choose Cover Image"),
                                                          ),
                                                      ],
                                                    ),
                                                  );
                                                },
                                              ),

                                            if (_prefillImageUrl == null &&
                                                _mediaData == null)
                                              ArticleMediaSection(
                                                mediaData: _mediaData,
                                                mediaFileName: _mediaFileName,
                                                isVideo: _isVideo,
                                                thumbnailData: _thumbnailData,
                                                getTitle: () =>
                                                    _titleController.text,
                                                getDescription: () =>
                                                    _quillController.document
                                                        .toPlainText(),
                                                onMediaPicked:
                                                    (bytes, fileName, isVideo) {
                                                  safeSet(() {
                                                    _mediaData = bytes;
                                                    _mediaFileName = fileName;
                                                    _isVideo = isVideo;
                                                    _thumbnailData = null;
                                                  });
                                                },
                                                onThumbnailPicked: (thumbnail) {
                                                  // Prevent update if this widget is no longer supposed to accept the callback
                                                  final mediaWillBeHidden =
                                                      _mediaData != null &&
                                                          _isVideo;
                                                  if (!mounted ||
                                                      mediaWillBeHidden) return;
                                                  setState(() =>
                                                      _thumbnailData =
                                                          thumbnail);
                                                },
                                                onLibraryImageSelected: (imageUrl) {
                                                  safeSet(() => _prefillImageUrl = imageUrl);
                                                  _showFlushbar(
                                                      "✅ Image selected from library!",
                                                      duration: 3,
                                                      isSuccess: true);
                                                },
                                                onGenerateImageTap: () async {
                                                  _showFlushbar(
                                                      "🎨 Generating article image...");
                                                  final club = _selectedClub ??
                                                      "Unknown";
                                                  final room =
                                                      _requestData?['responses']
                                                              ?['2'] ??
                                                          '';
                                                  final issue =
                                                      _requestData?['responses']
                                                              ?['1'] ??
                                                          '';
                                                  final apiKey = dotenv.env[
                                                          'OPENAI_API_KEY'] ??
                                                      '';

                                                  final url =
                                                      await AiImageService()
                                                          .generateAndStoreImage(
                                                    apiKey: apiKey,
                                                    club: club,
                                                    room: room,
                                                    issue: issue,
                                                  );

                                                  if (!mounted) return;
                                                  if (url != null) {
                                                    safeSet(() =>
                                                        _prefillImageUrl = url);
                                                    _showFlushbar(
                                                        "✅ Image generated successfully!",
                                                        duration: 3);
                                                  } else {
                                                    _showFlushbar(
                                                        "❌ Failed to generate image",
                                                        duration: 4);
                                                  }
                                                },
                                              ),

                                            const SizedBox(height: 24),
                                            ArticleContentSection(
                                              formKey: _formKey,
                                              isLoading: _isLoading,
                                              quillController: _quillController,
                                              editorFocusNode: _editorFocusNode,
                                              titleController: _titleController,
                                              descriptionController:
                                                  _descriptionController,
                                              onTitleChanged: (value) =>
                                                  _title = value,
                                            ),
                                            const SizedBox(height: 24),
                                            
                                            // Attachments Section
                                            Card(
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
                                                        Icon(Icons.attach_file, 
                                                          color: Colors.blueGrey[700],
                                                        ),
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
                                                    if (_attachments.isEmpty)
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
                                                      ListView.separated(
                                                        shrinkWrap: true,
                                                        physics: const NeverScrollableScrollPhysics(),
                                                        itemCount: _attachments.length,
                                                        separatorBuilder: (context, index) => 
                                                          const SizedBox(height: 8),
                                                        itemBuilder: (context, index) {
                                                          final attachment = _attachments[index];
                                                          return Container(
                                                            decoration: BoxDecoration(
                                                              color: Colors.grey[50],
                                                              borderRadius: BorderRadius.circular(8),
                                                              border: Border.all(
                                                                color: Colors.grey[300]!,
                                                              ),
                                                            ),
                                                            padding: const EdgeInsets.all(12),
                                                            child: Row(
                                                              children: [
                                                                Icon(
                                                                  _getFileIcon(attachment['type']),
                                                                  color: Colors.blueGrey[600],
                                                                  size: 24,
                                                                ),
                                                                const SizedBox(width: 12),
                                                                Expanded(
                                                                  child: Column(
                                                                    crossAxisAlignment:
                                                                      CrossAxisAlignment.start,
                                                                    children: [
                                                                      Text(
                                                                        attachment['name'],
                                                                        style: const TextStyle(
                                                                          fontWeight: FontWeight.w500,
                                                                        ),
                                                                        maxLines: 1,
                                                                        overflow: TextOverflow.ellipsis,
                                                                      ),
                                                                      Text(
                                                                        _formatFileSize(
                                                                          attachment['size']
                                                                        ),
                                                                        style: TextStyle(
                                                                          fontSize: 12,
                                                                          color: Colors.grey[600],
                                                                        ),
                                                                      ),
                                                                    ],
                                                                  ),
                                                                ),
                                                                IconButton(
                                                                  onPressed: () => 
                                                                    _removeAttachment(index),
                                                                  icon: const Icon(
                                                                    Icons.delete_outline,
                                                                    color: Colors.redAccent,
                                                                  ),
                                                                  tooltip: 'Remove attachment',
                                                                ),
                                                              ],
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 24),
                                            ArticleTargetingCard(
                                              selectedTargets: _selectedTargets,
                                              allJobTitles: _allJobTitles,
                                              specialTargets: _specialTargets,
                                              selectedClub: _selectedClub,
                                              onClubChanged: (club) => safeSet(
                                                  () => _selectedClub = club),
                                              onTargetsChanged: (targets) =>
                                                  safeSet(() =>
                                                      _selectedTargets =
                                                          targets),
                                            ),
                                            const SizedBox(height: 24),
                                            // Recurring Article Section
                                            _buildRecurringSection(),
                                            const SizedBox(height: 24),
                                            ArticleScheduleSection(
                                              postType: _postType,
                                              startDateTime: _startDateTime,
                                              endDateTime: _endDateTime,
                                              isPinned: _isPinned,
                                              isClubDirector: isClubDirector,
                                              sendTestNotification:
                                                  _sendTestNotification,
                                              sendNotification:
                                                  _sendNotification,
                                              sendPushNotification:
                                                  _sendPushNotification,
                                              onPostTypeChanged: (value) =>
                                                  setState(
                                                      () => _postType = value),
                                              onPickStartDate: () async {
                                                final picked =
                                                    await pickDateTime(context);
                                                if (picked != null) {
                                                  setState(() =>
                                                      _startDateTime = picked);
                                                }
                                              },
                                              onPickEndDate: () async {
                                                final picked =
                                                    await pickDateTime(context);
                                                if (picked != null) {
                                                  setState(() =>
                                                      _endDateTime = picked);
                                                }
                                              },
                                              onPinnedChanged: (v) => setState(
                                                  () => _isPinned = v ?? false),
                                              onSendTestChanged: (v) =>
                                                  setState(() =>
                                                      _sendTestNotification =
                                                          v ?? false),
                                              onSendChanged: (v) => setState(
                                                  () => _sendNotification =
                                                      v ?? false),
                                              onSendPushChanged: (v) =>
                                                  setState(() =>
                                                      _sendPushNotification =
                                                          v ?? false),
                                            ),
                                            const SizedBox(height: 24),
                                            ArticleActionButtons(
                                              isLoading: _isLoading,
                                              onSubmit: () async {
                                                safeSet(() => _isLoading =
                                                    true); // 🔥 Triggers spinner immediately

                                                try {
                                                  await _submit(); // Still calls the same method
                                                } catch (e) {
                                                  debugPrint('Post error: $e');
                                                  safeSet(() => _isLoading =
                                                      false); // Optional fallback in case of error
                                                }
                                              },
                                              onCancel: () {
                                                closeOverlayDrawer();
                                                Navigator.of(context).pop();
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ]))));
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
}
