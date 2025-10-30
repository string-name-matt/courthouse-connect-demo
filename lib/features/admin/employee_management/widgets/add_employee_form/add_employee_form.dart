// lib/features/admin/employee_management/widgets/add_employee_form/add_employee_form.dart

import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:shimmer/shimmer.dart';

import '../../../../../hr_board/hr_board_service.dart';
import '../../../../../hr_board/hr_card_model.dart';
import '../../../../../providers/job_titles_provider.dart';
import '../../../../../services/authorized_users_repo.dart';
import '../phone_number_formatter.dart';
import '../../../../../utils/phone_formatter.dart';
import '../../../../class_scheduling/providers/class_provider.dart';
import '../../../../../services/email_service.dart';
import '../../../../../services/cloud_functions_email_service.dart';
import '../../../../../services/email_templates/email_signature_request_template.dart';
import '../../../../../services/email_templates/welcome_employee_template.dart';
import '../../../../../config/email_config.dart';

// ---- Parts (each of these files must start with: `part of '../add_employee_form.dart';`) ----
part 'email_validation.dart';

part 'form_fields.dart';

part 'form_submission.dart'; // <- keep only once (no duplicates)
part 'image_upload.dart';

part 'sections/additional_information_section.dart';

part 'sections/contact_information_section.dart';

part 'sections/employment_details_section.dart';

part 'sections/personal_information_section.dart';

part 'sections/instructor_assignment_section.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Widget
// ─────────────────────────────────────────────────────────────────────────────

class AddEmployeeForm extends ConsumerStatefulWidget {
  const AddEmployeeForm({Key? key}) : super(key: key);

  @override
  ConsumerState<AddEmployeeForm> createState() => _AddEmployeeFormState();
}

// ─────────────────────────────────────────────────────────────────────────────
// State
// NOTE: All private state lives here. The split files add behavior via
// `extension`s on _AddEmployeeFormState.
// ─────────────────────────────────────────────────────────────────────────────

class _AddEmployeeFormState extends ConsumerState<AddEmployeeForm> {
  // Form + controllers
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _employeeNumberController =
      TextEditingController();
  final TextEditingController _elevatePhoneController = TextEditingController();
  final TextEditingController _elevateExtensionController =
      TextEditingController();

  // Controllers map for editable date fields (DOB, Hire Date, etc.)
  final Map<String, TextEditingController> _dateControllers = {};

  // Focus
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();

  // Model fields
  String? _selectedJobTitle;
  String? _selectedBenefitTier;
  DateTime? _selectedDob;
  DateTime? _selectedHireDate;
  bool _isAdmin = false;
  bool _isActive = true;
  bool _managerForms = false;
  bool _isFloater = false;
  String? _profilePictureUrl;
  File? _selectedImage;

  // Tech request fields
  bool _keysIssued = false;
  bool _newTechRequest = false;
  bool _needsEmailSignature = false;
  bool _needsComputerLogin = false;
  bool _needsAbcAccess = false;
  bool _needsAbcBooking = false;
  bool _needsPhoneNumber = false;
  bool _takingOverPhone = false;
  final TextEditingController _oldEmployeePhoneController = TextEditingController();
  final TextEditingController _clubComputerController = TextEditingController();
  final TextEditingController _otherTechNotesController = TextEditingController();

  // Instructor fields
  bool _isInstructor = false;
  List<String> _selectedClassNames = [];

  // Welcome email
  bool _sendWelcomeEmail = true;
  bool _sendCPREmail = true; // New: Send CPR email toggle

  // UI state
  bool _isLoading = false;
  bool _showUploadOption = false;
  bool _isDuplicateEmail = false;
  bool _isCheckingEmail = false;
  bool _isUploadingImage = false;

  // Timers
  Timer? _debounceTimer;

  // Constants
  final List<String> managerPositions = const [
    'Department Coordinator',
    'Program Coordinator',
    'Club Director',
    'Hospitality Manager',
    'Corporate Staff',
    'Fitness Manager',
    'Corporate Director',
    'Admin',
  ];

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_debouncedEmailCheck);
  }

  @override
  void dispose() {
    _emailFocusNode.dispose();
    _phoneFocusNode.dispose();
    _emailController.removeListener(_debouncedEmailCheck);
    _debounceTimer?.cancel();

    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _employeeNumberController.dispose();
    _elevatePhoneController.dispose();
    _elevateExtensionController.dispose();
    _oldEmployeePhoneController.dispose();
    _clubComputerController.dispose();
    _otherTechNotesController.dispose();
    for (final c in _dateControllers.values) {
      c.dispose();
    }

    super.dispose();
  }

  // Debounced email duplicate check – this must be a real instance method so
  // we can pass it as a listener tear-off.
  void _debouncedEmailCheck() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 600), () async {
      if (!mounted) return;
      final email = _emailController.text.trim();
      if (email.isEmpty) {
        setState(() {
          _isDuplicateEmail = false;
          _isCheckingEmail = false;
        });
        return;
      }
      setState(() => _isCheckingEmail = true);

      // `_checkEmailAndDuplicate` will be provided by the EmailValidation extension.
      final isDup = await _checkEmailAndDuplicate(email);

      if (!mounted) return;
      setState(() {
        _isDuplicateEmail = isDup;
        _isCheckingEmail = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final maxDialogWidth = screenWidth > 600 ? 700.0 : screenWidth * 0.9;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      elevation: 8.0,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        constraints: BoxConstraints(
          maxWidth: maxDialogWidth,
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        padding: const EdgeInsets.all(24.0),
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
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Add New Employee',
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w900,
                      color: Colors.blueGrey[900],
                      fontSize: 28,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.blueGrey),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The following builders are provided by extensions
                        this.buildPersonalInformationSection(),
                        const SizedBox(height: 24),
                        this.buildContactInformationSection(),
                        const SizedBox(height: 24),
                        this.buildEmploymentDetailsSection(),
                        const SizedBox(height: 24),
                        this.buildAdditionalInformationSection(),
                        const SizedBox(height: 24),
                        this.buildInstructorAssignmentSection(),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Footer actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade200,
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  )
                ],
                gradient: LinearGradient(
                  colors: [Colors.white, Colors.grey.shade50],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () async {
                      if (_formHasData()) {
                        final discard = await _confirmDiscardChanges();
                        if (discard) Navigator.of(context).pop();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.blueGrey[400]!),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      minimumSize: const Size(120, 0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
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
                    style: ElevatedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.blueGrey[800],
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      minimumSize: const Size(120, 0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      elevation: 4,
                    ).copyWith(
                      backgroundColor:
                          MaterialStateProperty.resolveWith((states) {
                        if (states.contains(MaterialState.pressed)) {
                          return Colors.blueGrey[900];
                        }
                        return Colors.blueGrey[800];
                      }),
                    ),
                    onPressed: _isLoading || _isDuplicateEmail
                        ? null
                        : () => this._addEmployeeToFirestore(),
                    // extension method
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text("Submit",
                            style: GoogleFonts.roboto(fontSize: 16)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _formHasData() {
    return _firstNameController.text.isNotEmpty ||
        _lastNameController.text.isNotEmpty ||
        _emailController.text.isNotEmpty ||
        _phoneController.text.isNotEmpty ||
        _employeeNumberController.text.isNotEmpty ||
        _elevatePhoneController.text.isNotEmpty ||
        _elevateExtensionController.text.isNotEmpty ||
        _selectedJobTitle != null ||
        _selectedBenefitTier != null ||
        _selectedDob != null ||
        _selectedHireDate != null ||
        _profilePictureUrl != null ||
        _selectedImage != null;
  }

  Future<bool> _confirmDiscardChanges() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Discard changes?"),
            content: const Text(
              "You have unsaved changes. Are you sure you want to close this form?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text("Discard"),
              ),
            ],
          ),
        ) ??
        false;
  }
}
