import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart'; // For kIsWeb
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:shimmer/shimmer.dart'; // For Shimmer effect

import '../../../../models/user_model.dart'; // Replace with your UserModel import
import '../../../../providers/job_titles_provider.dart';
import '../../../../services/admin_users_api.dart';
import '../../../../services/authorized_users_repo.dart';
import '../../../../services/email_alias_lookup.dart';
import '../../../authentication/providers/all_users_provider.dart';
import '../../../class_scheduling/providers/class_provider.dart';
import './phone_number_formatter.dart';
import '../../../../utils/phone_formatter.dart';

void showEditEmployeeDialog(BuildContext context, UserModel user) {
  showDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black54,
    builder: (context) => EditEmployeeDialog(user: user),
  );
}

class EditEmployeeDialog extends ConsumerStatefulWidget {
  final UserModel user;

  const EditEmployeeDialog({Key? key, required this.user}) : super(key: key);

  @override
  _EditEmployeeDialogState createState() => _EditEmployeeDialogState();
}

class _EditEmployeeDialogState extends ConsumerState<EditEmployeeDialog> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for text fields
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _phoneController;
  late TextEditingController _employeeNumberController;
  late TextEditingController _elevatePhoneController;
  late TextEditingController _elevateExtensionController;
  late TextEditingController _primaryEmailController;

  // State variables
  String? _selectedJobTitle;
  String? _selectedBenefitTier;
  DateTime? _selectedDob;
  DateTime? _selectedHireDate;
  bool _isAdmin = false;
  bool _isActive = true;
  bool _isFloater = false;
  bool _managerForms = false;
  bool _requiresPasswordChange = false;
  bool _isInstructor = false;
  List<String> _selectedClassNames = [];
  String? _profilePictureUrl;
  File? _selectedImage;
  bool _isLoading = false;
  bool _isUploadingImage = false;

  final List<String> managerPositions = [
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
    // Initialize controllers and state with existing user data
    _firstNameController = TextEditingController(text: widget.user.firstName);
    _lastNameController = TextEditingController(text: widget.user.lastName);
    _phoneController = TextEditingController(text: PhoneFormatter.formatForDisplay(widget.user.phone));
    _employeeNumberController = TextEditingController(
        text: widget.user.employeeNumber?.toString() ?? '');
    _elevatePhoneController = TextEditingController(text: widget.user.elevatePhone != null ? PhoneFormatter.formatForDisplay(widget.user.elevatePhone!) : '');
    _elevateExtensionController = TextEditingController(text: widget.user.elevateExtension ?? '');
    _primaryEmailController = TextEditingController(text: widget.user.primaryEmail ?? '');
    _selectedJobTitle = widget.user.jobTitle;

    // Clean and validate benefitTier
    _selectedBenefitTier =
        widget.user.benefitTier.trim(); // Remove extra spaces
    const validTiers = ["Tier 1", "Tier 2", "Tier 3"];
    if (_selectedBenefitTier != null &&
        !validTiers.contains(_selectedBenefitTier)) {
      print(
          "Warning: Invalid benefit tier '$_selectedBenefitTier'. Setting to null.");
      _selectedBenefitTier = null; // Reset to null if invalid
    }

    _selectedDob = _parseDate(widget.user.dob);
    _selectedHireDate = _parseDate(widget.user.hireDate);
    _isAdmin = widget.user.isAdmin;
    _isActive = widget.user.isActive;
    _isFloater = widget.user.isFloater;
    _managerForms = widget.user.managerForms;
    _requiresPasswordChange = widget.user.requiresPasswordChange;
    _isInstructor = widget.user.isInstructor;
    _selectedClassNames = List<String>.from(widget.user.classesTaught);
    _profilePictureUrl = widget.user.profilePictureUrl;
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _employeeNumberController.dispose();
    _elevatePhoneController.dispose();
    _elevateExtensionController.dispose();
    _primaryEmailController.dispose();
    super.dispose();
  }

  // Helper method to parse dates safely
  DateTime? _parseDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return null;
    try {
      return DateFormat('M/d/yyyy').parse(dateString);
    } catch (e) {
      print('Invalid date format: $dateString');
      return null;
    }
  }

  Future<void> _pickImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        if (kIsWeb) {
          _selectedImage = null;
          _uploadImageWeb(result.files.single);
        } else {
          _selectedImage = File(result.files.single.path!);
          _uploadImage();
        }
      });
    }
  }

  Future<void> _uploadImage() async {
    if (_selectedImage == null) return;

    setState(() => _isUploadingImage = true);

    try {
      final fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${path.basename(_selectedImage!.path)}';
      final storageRef =
          FirebaseStorage.instance.ref().child('profile_pictures/$fileName');
      final uploadTask = storageRef.putFile(_selectedImage!);
      final snapshot = await uploadTask.whenComplete(() => null);
      final downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _profilePictureUrl = downloadUrl;
        _isUploadingImage = false;
      });
    } catch (e) {
      setState(() => _isUploadingImage = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("Failed to upload image: $e"),
            backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _uploadImageWeb(PlatformFile file) async {
    if (file.bytes == null) return;

    setState(() => _isUploadingImage = true);

    try {
      final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.name}';
      final storageRef =
          FirebaseStorage.instance.ref().child('profile_pictures/$fileName');
      final uploadTask = storageRef.putData(file.bytes!);
      final snapshot = await uploadTask.whenComplete(() => null);
      final downloadUrl = await snapshot.ref.getDownloadURL();

      setState(() {
        _profilePictureUrl = downloadUrl;
        _isUploadingImage = false;
      });
    } catch (e) {
      setState(() => _isUploadingImage = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text("Failed to upload image: $e"),
            backgroundColor: Colors.red),
      );
    }
  }

  void _updateEmployee() async {
    if (_formKey.currentState?.validate() != true) return;

    setState(() => _isLoading = true);

    final employeeData = {
      'firstName': _firstNameController.text.trim(),
      'lastName': _lastNameController.text.trim(),
      'phone': PhoneFormatter.cleanForStorage(_phoneController.text.trim()),
      'primaryEmail': _primaryEmailController.text.trim().isEmpty ? null : _primaryEmailController.text.trim(),
      'jobTitle': _selectedJobTitle,
      'managerForms': _managerForms, // Now editable by user instead of auto-set
      'benefitTier': _selectedBenefitTier?.trim(), // Trim to keep data clean
      'dob': _selectedDob != null
          ? DateFormat('M/d/yyyy').format(_selectedDob!)
          : null,
      'hireDate': _selectedHireDate != null
          ? DateFormat('M/d/yyyy').format(_selectedHireDate!)
          : null,
      'isAdmin': _isAdmin,
      'isActive': _isActive,
      'employeeNumber':
          int.tryParse(_employeeNumberController.text.trim()) ?? 0,
      'profilePictureUrl': _profilePictureUrl,
      'elevatePhone': _elevatePhoneController.text.trim().isEmpty ? null : PhoneFormatter.cleanForStorage(_elevatePhoneController.text.trim()),
      'elevateExtension': _elevateExtensionController.text.trim().isEmpty ? null : _elevateExtensionController.text.trim(),
      'isFloater': _isFloater,
      'requiresPasswordChange': _requiresPasswordChange,
      'isInstructor': _isInstructor,
      'classesTaught': _selectedClassNames,
    };

    try {
      // Use UID-first approach with legacy fallback
      final lookup = EmailAliasLookup();
      final targetUid = widget.user.id ?? await lookup.uidForEmail(widget.user.email.toLowerCase());
      if (targetUid == null) {
        throw Exception('Could not resolve UID for user.');
      }

      // TODO(uid-migration): remove legacyEmailLower once dualWriteDuringMigration=false
      await AuthorizedUsersRepo().upsertUserProfile(
        targetUid,
        employeeData,
        legacyEmailLower: widget.user.email.toLowerCase(),
      );

      ref.invalidate(allUsersProvider); // Refresh the employee list
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Employee updated successfully!"),
            backgroundColor: Colors.green),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error updating employee: $e'),
            backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  bool _formHasChanges() {
    final currentDob = _selectedDob != null
        ? DateFormat('M/d/yyyy').format(_selectedDob!)
        : null;
    final currentHireDate = _selectedHireDate != null
        ? DateFormat('M/d/yyyy').format(_selectedHireDate!)
        : null;
    final currentEmployeeNumber =
        int.tryParse(_employeeNumberController.text.trim());

    // Helper to compare lists
    bool listsEqual(List<String> a, List<String> b) {
      if (a.length != b.length) return false;
      final sortedA = List<String>.from(a)..sort();
      final sortedB = List<String>.from(b)..sort();
      for (int i = 0; i < sortedA.length; i++) {
        if (sortedA[i] != sortedB[i]) return false;
      }
      return true;
    }

    return _firstNameController.text.trim() != widget.user.firstName ||
        _lastNameController.text.trim() != widget.user.lastName ||
        PhoneFormatter.cleanForStorage(_phoneController.text.trim()) != widget.user.phone ||
        _primaryEmailController.text.trim() != (widget.user.primaryEmail ?? '') ||
        _selectedJobTitle != widget.user.jobTitle ||
        _selectedBenefitTier != widget.user.benefitTier ||
        currentDob != widget.user.dob ||
        currentHireDate != widget.user.hireDate ||
        _isAdmin != widget.user.isAdmin ||
        _isActive != widget.user.isActive ||
        currentEmployeeNumber != widget.user.employeeNumber ||
        _profilePictureUrl != widget.user.profilePictureUrl ||
        PhoneFormatter.cleanForStorage(_elevatePhoneController.text.trim()) != (widget.user.elevatePhone ?? '') ||
        _elevateExtensionController.text.trim() != (widget.user.elevateExtension ?? '') ||
        _isFloater != widget.user.isFloater ||
        _managerForms != widget.user.managerForms ||
        _requiresPasswordChange != widget.user.requiresPasswordChange ||
        _isInstructor != widget.user.isInstructor ||
        !listsEqual(_selectedClassNames, widget.user.classesTaught);
  }

  Future<bool> _confirmDiscardChanges() async {
    return await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Discard changes?"),
            content: const Text(
                "You have unsaved changes. Are you sure you want to close this form?"),
            actions: [
              TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text("Cancel")),
              TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text("Discard")),
            ],
          ),
        ) ??
        false;
  }

  bool _isGmailOrCourthouseEmail(String email) {
    final lowerEmail = email.toLowerCase();
    return lowerEmail.endsWith('@gmail.com') ||
        lowerEmail.endsWith('@courthousefit.com');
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
                    'Edit Employee',
                    style: GoogleFonts.roboto(
                      fontWeight: FontWeight.w900,
                      color: Colors.blueGrey[900],
                      fontSize: 28,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.blueGrey),
                    onPressed: () async {
                      if (_formHasChanges()) {
                        final discard = await _confirmDiscardChanges();
                        if (discard) Navigator.of(context).pop();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                  ),
                ],
              ),
            ),
            // Form Content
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
                        // Personal Information Section
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Personal Information',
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
                                      child: _buildTextField(
                                        _firstNameController,
                                        "First Name",
                                        tooltip:
                                            "Enter the employee's first name",
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _buildTextField(
                                        _lastNameController,
                                        "Last Name",
                                        tooltip:
                                            "Enter the employee's last name",
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _buildDatePickerField(
                                  _selectedDob,
                                  "Date of Birth",
                                  (value) =>
                                      setState(() => _selectedDob = value),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Contact Information Section
                        // Contact Information Section
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Contact Information',
                                  style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    color: Colors.blueGrey[800],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Email: ${widget.user.email}',
                                  style: GoogleFonts.roboto(
                                      fontSize: 16,
                                      color: Colors.blueGrey[700]),
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  _primaryEmailController,
                                  "Primary Email",
                                  isRequired: false,
                                  tooltip: "Optional alternate email for login (helps with login issues when using personal email)",
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  _phoneController,
                                  "Phone",
                                  tooltip: "Enter a phone number",
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  "Profile Image",
                                  style: GoogleFonts.roboto(
                                    fontSize: 14,
                                    color: Colors.blueGrey[700],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (widget.user.email != null &&
                                    !_isGmailOrCourthouseEmail(
                                        widget.user.email))
                                  Row(
                                    children: [
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blueGrey[700],
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 8),
                                          shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8)),
                                        ),
                                        onPressed: _pickImage,
                                        child: Text(
                                          "Update Image",
                                          style: GoogleFonts.roboto(
                                              fontSize: 14,
                                              color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      if (_selectedImage != null ||
                                          _profilePictureUrl != null)
                                        Row(
                                          children: [
                                            if (_isUploadingImage)
                                              Shimmer.fromColors(
                                                baseColor: Colors.grey[300]!,
                                                highlightColor:
                                                    Colors.grey[100]!,
                                                child: Container(
                                                  width: 100,
                                                  height: 100,
                                                  color: Colors.white,
                                                ),
                                              )
                                            else
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: _selectedImage != null
                                                    ? Image.file(
                                                        _selectedImage!,
                                                        width: 100,
                                                        height: 100,
                                                        fit: BoxFit.cover,
                                                      )
                                                    : (_profilePictureUrl !=
                                                                null &&
                                                            _profilePictureUrl!
                                                                .isNotEmpty
                                                        ? Image.network(
                                                            _profilePictureUrl!,
                                                            width: 100,
                                                            height: 100,
                                                            fit: BoxFit.cover,
                                                          )
                                                        : Image.asset(
                                                            'assets/images/default_profile.png',
                                                            width: 100,
                                                            height: 100,
                                                            fit: BoxFit.cover,
                                                          )),
                                              ),
                                            const SizedBox(width: 8),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.remove_circle,
                                                  color: Colors.red),
                                              onPressed: () => setState(() {
                                                _selectedImage = null;
                                                _profilePictureUrl = null;
                                              }),
                                            ),
                                          ],
                                        ),
                                    ],
                                  )
                                else
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      "Profile image is managed by Google for Gmail accounts.",
                                      style: GoogleFonts.roboto(
                                          fontSize: 12,
                                          color: Colors.grey[600]),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Employment Details Section
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Employment Details',
                                  style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    color: Colors.blueGrey[800],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildDatePickerField(
                                  _selectedHireDate,
                                  "Hire Date",
                                  (value) =>
                                      setState(() => _selectedHireDate = value),
                                ),
                                const SizedBox(height: 16),
                                Consumer(
                                  builder: (context, ref, _) {
                                    final jobTitles =
                                        ref.watch(jobTitlesProvider);
                                    return jobTitles.when(
                                      data: (titles) => _buildDropdownField(
                                        _selectedJobTitle,
                                        titles,
                                        "Job Title",
                                        (value) => setState(
                                            () => _selectedJobTitle = value),
                                        tooltip:
                                            "Select the employee's job title",
                                      ),
                                      loading: () =>
                                          const CircularProgressIndicator(),
                                      error: (_, __) => const Text(
                                          "Failed to load job titles"),
                                    );
                                  },
                                ),
                                const SizedBox(height: 16),
                                _buildDropdownField(
                                  _selectedBenefitTier,
                                  ["Tier 1", "Tier 2", "Tier 3"],
                                  "Benefit Tier",
                                  (value) => setState(
                                      () => _selectedBenefitTier = value),
                                  tooltip: "Select the employee's benefit tier",
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  _employeeNumberController,
                                  "Employee Number",
                                  tooltip: "Enter the employee number",
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Elevate Information Section
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Elevate Information',
                                  style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    color: Colors.blueGrey[800],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  _elevatePhoneController,
                                  "Elevate Phone",
                                  isRequired: false,
                                  tooltip: "Enter the employee's Elevate work phone number",
                                ),
                                const SizedBox(height: 16),
                                _buildTextField(
                                  _elevateExtensionController,
                                  "Elevate Extension",
                                  isRequired: false,
                                  tooltip: "Enter the employee's Elevate extension",
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Additional Information Section
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Additional Information',
                                  style: GoogleFonts.roboto(
                                    fontSize: 18,
                                    color: Colors.blueGrey[800],
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                _buildSwitchField(
                                  "Is Admin",
                                  _isAdmin,
                                  (value) => setState(() => _isAdmin = value),
                                ),
                                const SizedBox(height: 16),
                                _buildSwitchField(
                                  "Is Active",
                                  _isActive,
                                  (value) => setState(() => _isActive = value),
                                ),
                                const SizedBox(height: 16),
                                _buildSwitchField(
                                  "Is Floater",
                                  _isFloater,
                                  (value) => setState(() => _isFloater = value),
                                ),
                                const SizedBox(height: 16),
                                _buildSwitchField(
                                  "Manager Forms",
                                  _managerForms,
                                  (value) => setState(() => _managerForms = value),
                                ),
                                const SizedBox(height: 16),
                                _buildSwitchField(
                                  "Requires Password Change",
                                  _requiresPasswordChange,
                                  (value) => setState(() => _requiresPasswordChange = value),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        // Instructor Assignment Section
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Instructor Assignment',
                                      style: GoogleFonts.roboto(
                                        fontSize: 18,
                                        color: Colors.blueGrey[800],
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Switch(
                                      value: _isInstructor,
                                      onChanged: (value) => setState(() => _isInstructor = value),
                                      activeColor: Colors.blueGrey,
                                      activeTrackColor: Colors.blueGrey.withOpacity(0.5),
                                    ),
                                  ],
                                ),
                                if (_isInstructor) ...[
                                  const SizedBox(height: 16),
                                  Text(
                                    'Assigned Classes',
                                    style: GoogleFonts.roboto(
                                      fontSize: 14,
                                      color: Colors.blueGrey[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Consumer(
                                    builder: (context, ref, _) {
                                      final classesAsync = ref.watch(classProvider);
                                      return classesAsync.when(
                                        data: (classes) {
                                          final classNames = classes.map((c) => c.name).toList();
                                          return Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: classNames.map((className) {
                                              final isSelected = _selectedClassNames.contains(className);
                                              return FilterChip(
                                                label: Text(className),
                                                selected: isSelected,
                                                onSelected: (selected) {
                                                  setState(() {
                                                    if (selected) {
                                                      _selectedClassNames.add(className);
                                                    } else {
                                                      _selectedClassNames.remove(className);
                                                    }
                                                  });
                                                },
                                                selectedColor: Colors.blueGrey[300],
                                                checkmarkColor: Colors.white,
                                              );
                                            }).toList(),
                                          );
                                        },
                                        loading: () => const CircularProgressIndicator(),
                                        error: (_, __) => Text(
                                          'Failed to load classes',
                                          style: TextStyle(color: Colors.red[700]),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                      color: Colors.grey.shade200,
                      blurRadius: 10,
                      offset: const Offset(0, -2))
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
                      if (_formHasChanges()) {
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
                          borderRadius: BorderRadius.circular(10.0)),
                    ),
                    child: Text(
                      'Cancel',
                      style: GoogleFonts.roboto(
                          fontSize: 16, color: Colors.blueGrey[700]),
                    ),
                  ),
                  const SizedBox(width: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey[800],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      minimumSize: const Size(120, 0),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.0)),
                      elevation: 4,
                    ).copyWith(
                      backgroundColor:
                          MaterialStateProperty.resolveWith((states) {
                        if (states.contains(MaterialState.pressed))
                          return Colors.blueGrey[900];
                        return Colors.blueGrey[800];
                      }),
                    ),
                    onPressed: _isLoading ? null : _updateEmployee,
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : Text("Save", style: GoogleFonts.roboto(fontSize: 16)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    bool isRequired = true,
    String? tooltip,
  }) {
    return Tooltip(
      message: tooltip ?? "",
      child: TextFormField(
        controller: controller,
        keyboardType: (label == "Phone" || label == "Elevate Phone")
            ? TextInputType.phone
            : label == "Employee Number"
                ? TextInputType.number
                : TextInputType.text,
        inputFormatters: (label == "Phone" || label == "Elevate Phone") ? [PhoneNumberFormatter()] : null,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.roboto(
              fontWeight: FontWeight.w600, color: Colors.blueGrey),
          hintText: (label == "Phone" || label == "Elevate Phone") ? "(   ) ###-####" : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.blueGrey, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          errorStyle: const TextStyle(color: Colors.redAccent),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) {
            return "Please enter $label";
          }
          return null;
        },
      ),
    );
  }

  Widget _buildDropdownField(String? value, List<String> items, String label,
      void Function(String?) onChanged,
      {String? tooltip}) {
    print('Dropdown - Label: $label, Value: $value, Items: $items'); // Debug
    return Tooltip(
      message: tooltip ?? "",
      child: DropdownButtonFormField<String>(
        value: value,
        items: items
            .map((item) => DropdownMenuItem(value: item, child: Text(item)))
            .toList(),
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.roboto(
              fontWeight: FontWeight.w600, color: Colors.blueGrey),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.blueGrey, width: 2),
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          errorStyle: const TextStyle(color: Colors.redAccent),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        validator: (value) =>
            value == null || value.isEmpty ? "Please select $label" : null,
      ),
    );
  }

  Widget _buildDatePickerField(
      DateTime? value, String label, void Function(DateTime?) onChanged) {
    return Tooltip(
      message: "Select the $label",
      child: TextFormField(
        readOnly: true,
        controller: TextEditingController(
            text: value != null ? DateFormat('M/d/yyyy').format(value) : ""),
        onTap: () async {
          final pickedDate = await showDatePicker(
            context: context,
            initialDate: value ?? DateTime.now(),
            firstDate: DateTime(1900),
            lastDate: DateTime.now(),
          );
          if (pickedDate != null) onChanged(pickedDate);
        },
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.roboto(
              fontWeight: FontWeight.w600, color: Colors.blueGrey),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.blueGrey, width: 2),
          ),
          suffixIcon: const Icon(Icons.calendar_today, color: Colors.blueGrey),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          errorStyle: const TextStyle(color: Colors.redAccent),
          filled: true,
          fillColor: Colors.grey.shade50,
        ),
        validator: (value) =>
            value?.isEmpty ?? true ? "Please select $label" : null,
      ),
    );
  }

  Widget _buildSwitchField(
      String label, bool value, void Function(bool) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: GoogleFonts.roboto(
                  fontWeight: FontWeight.w600, color: Colors.blueGrey),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.blueGrey,
              activeTrackColor: Colors.blueGrey.withOpacity(0.5),
            ),
          ],
        ),
        if (label == "Is Admin")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Grant administrative privileges, enabling access to advanced features and settings. Use cautiously.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        if (label == "Is Active")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Activate the employee's account for login and access. Deactivation can be used to temporarily restrict access.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        if (label == "Is Floater")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Mark as floater if employee can work across multiple clubs.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        if (label == "Manager Forms")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Grant access to manager-only forms and administrative features.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
        if (label == "Requires Password Change")
          Padding(
            padding: const EdgeInsets.only(left: 8.0, top: 4.0),
            child: Text(
              "Force password change on next login for security purposes.",
              style: GoogleFonts.roboto(fontSize: 12, color: Colors.grey[600]),
            ),
          ),
      ],
    );
  }
}
