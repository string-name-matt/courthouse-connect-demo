part of 'add_employee_form.dart';

extension FormSubmission on _AddEmployeeFormState {
  Future<void> _addEmployeeToFirestore() async {
    // Optional: run a final duplicate check before submit
    if (_emailController.text.isNotEmpty) {
      await this._checkEmailAndDuplicate(_emailController.text);
    }

    if (_formKey.currentState?.validate() != true || _isDuplicateEmail) {
      return;
    }

    setState(() => _isLoading = true);

    final email = _emailController.text.trim().toLowerCase();
    final isGmail =
        email.endsWith('@gmail.com') || email.endsWith('@courthousefit.com');
    final requiresPasswordChange = !isGmail;
    final employeeNumber =
        int.tryParse(_employeeNumberController.text.trim()) ?? 0;

    // We'll fill these after creating the Firebase Auth user
    String? newEmployeeUid;
    String? finalProfileUrl = _profilePictureUrl;

    FirebaseApp? secondary;
    try {
      // Show loading dialog
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Text('Creating Employee...'),
              ],
            ),
          ),
        );
      }

      // 1) Create the user in Auth using a SECONDARY app to avoid session swap
      final primary = Firebase.app();
      secondary = await Firebase.initializeApp(
        name: 'secondary-add-employee',
        options: primary.options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondary);

      // Use a known temp password (from the old working code)
      const tempPassword = "CourthouseConnect1977!";

      final cred = await secondaryAuth.createUserWithEmailAndPassword(
        email: email,
        password: tempPassword,
      );
      newEmployeeUid = cred.user?.uid;

      // Update display name
      final displayName =
          '${_firstNameController.text.trim()} ${_lastNameController.text.trim()}';
      await cred.user?.updateDisplayName(displayName);

      print('Created Firebase Auth user with UID: $newEmployeeUid');

      // 2) Upload profile image (if any) under the new UID
      finalProfileUrl = await this._uploadProfileImageIfNeeded(newEmployeeUid!);

      // 3) Build employee Firestore payload (adapted for UID-based system)
      final employeeData = {
        "businessId": "courthouse_club_fitness",
        "firstName": _firstNameController.text.trim(),
        "lastName": _lastNameController.text.trim(),
        "primaryEmail": email,
        // New primary email field
        "email": email,
        // Keep for compatibility
        "displayName": displayName,
        "phone": PhoneFormatter.cleanForStorage(_phoneController.text.trim()),
        "jobTitle": _selectedJobTitle,
        "managerForms": managerPositions.contains(_selectedJobTitle),
        "benefitTier": _selectedBenefitTier,
        "dob": _selectedDob != null
            ? DateFormat('M/d/yyyy').format(_selectedDob!)
            : null,
        "hireDate": _selectedHireDate != null
            ? DateFormat('M/d/yyyy').format(_selectedHireDate!)
            : null,
        "isAdmin": _isAdmin,
        "isActive": _isActive,
        "employeeNumber": employeeNumber,
        "files": null,
        "lastSignInTime": null,
        "profilePictureUrl": finalProfileUrl,
        "requiresPasswordChange": requiresPasswordChange,
        "uid": newEmployeeUid,
        "createdAt": FieldValue.serverTimestamp(),
        "elevatePhone": _elevatePhoneController.text.trim().isEmpty
            ? null
            : PhoneFormatter.cleanForStorage(
                _elevatePhoneController.text.trim()),
        "elevateExtension": _elevateExtensionController.text.trim().isEmpty
            ? null
            : _elevateExtensionController.text.trim(),
        "isFloater": _isFloater,
        "isInstructor": _isInstructor,
        "classesTaught": _selectedClassNames,
      };

      // 4) Write Firestore record using UID as document ID
      final repo = AuthorizedUsersRepo();
      await repo.upsertUserProfile(newEmployeeUid, employeeData);

      // 5) Assign instructor to classes if applicable
      if (_isInstructor && _selectedClassNames.isNotEmpty) {
        await _assignInstructorToClasses(email);
      }

      // 6) Send email notifications if needed
      await _sendEmailNotifications(
        email: email,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
      );

      // 7) Create HR Board card for new hire
      await _createHrBoardCard(
        employeeId: newEmployeeUid,
        email: email,
        displayName: displayName,
      );

      if (!mounted) return;

      // Close loading dialog
      Navigator.of(context).pop();

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              "Employee added successfully! Refresh the app to see the new employee."),
          backgroundColor: Colors.green,
        ),
      );

      _resetForm();
      Navigator.of(context).pop(); // Close the add employee dialog
    } catch (e) {
      if (!mounted) return;

      // Close loading dialog if it's open
      Navigator.of(context).pop();

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Failed to add employee: $e"),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      // Clean up the secondary app so we don't leak instances
      try {
        await secondary?.delete();
      } catch (_) {
        // no-op
      }
    }
  }

  /// Sends email notifications based on tech request checkboxes and welcome email
  Future<void> _sendEmailNotifications({
    required String email,
    required String firstName,
    required String lastName,
  }) async {
    try {
      // Import the new Cloud Functions email service
      final emailService = CloudFunctionsEmailService();

      // Send welcome email to the new employee if checkbox is checked
      if (_sendWelcomeEmail) {
        final welcomeResult = await emailService.sendWelcomeEmail(
          firstName: firstName,
          lastName: lastName,
          email: email,
          includeCPR: _sendCPREmail, // Use the CPR toggle
        );

        if (welcomeResult.success) {
          print('✅ Welcome email sent to $email (CPR included: $_sendCPREmail)');
        } else {
          print('⚠️ Failed to send welcome email: ${welcomeResult.message}');
        }
      }

      // Send email signature request if needed
      // Note: This still uses the old email service for now
      // TODO: Consider migrating to Cloud Functions as well
      if (_newTechRequest && _needsEmailSignature) {
        const recipientEmail = EmailConfig.emailSignatureRecipient;

        final template = EmailSignatureRequestTemplate(
          firstName: firstName,
          lastName: lastName,
          email: email,
          phone: PhoneFormatter.cleanForStorage(_phoneController.text.trim()),
          jobTitle: _selectedJobTitle,
        );

        // Using old email service for signature requests (temporarily)
        // Email signature requests can be handled separately or migrated to Cloud Functions later
        try {
          final oldEmailService = EmailService();
          final result = await oldEmailService.sendTemplateEmail(
            to: recipientEmail,
            template: template,
          );

          if (result.success) {
            print('✅ Email signature request sent to $recipientEmail');
          } else {
            print('⚠️ Failed to send email signature request: ${result.message}');
          }
        } catch (e) {
          print('⚠️ Email signature request temporarily unavailable: $e');
          // Email signature request can be handled manually if needed
        }
      }

      // Add more email notifications here for other tech requirements as needed
      // Example:
      // if (_needsComputerLogin) {
      //   // Send computer login setup email
      // }
    } catch (e) {
      print('❌ Error sending email notifications: $e');
      // Don't throw - we don't want email failures to block employee creation
    }
  }

  /// Assigns the instructor to the selected classes in Firestore
  Future<void> _assignInstructorToClasses(String employeeEmail) async {
    try {
      // Update each class document to include this instructor's email
      for (final className in _selectedClassNames) {
        final classQuery = await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('classes')
            .where("name", isEqualTo: className)
            .get();

        if (classQuery.docs.isNotEmpty) {
          final classRef = classQuery.docs.first.reference;
          await classRef.update({
            "instructors": FieldValue.arrayUnion([employeeEmail])
          });
          print('✅ Updated class $className with instructor $employeeEmail');
        } else {
          print('⚠️ Class $className not found in Firestore');
        }
      }
    } catch (e) {
      print('❌ Failed to assign instructor to classes: $e');
      // Don't throw - we don't want this to block employee creation
    }
  }

  /// Creates an HR Board card when a new employee is added
  Future<void> _createHrBoardCard({
    required String employeeId,
    required String email,
    required String displayName,
  }) async {
    try {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid;
      if (currentUserId == null) return;

      // Build tech notes if tech request is needed
      String notes = 'Auto-created from Add Employee form';
      if (_newTechRequest) {
        final techDetails = <String>[];
        if (_needsEmailSignature) techDetails.add('• Needs Email Signature');
        if (_needsComputerLogin) techDetails.add('• Needs Computer Login');
        if (_needsAbcAccess) techDetails.add('• Needs ABC Access');
        if (_needsAbcBooking)
          techDetails.add('• Needs to Book Appointments in ABC');
        if (_needsPhoneNumber)
          techDetails.add('• Needs Phone Number & Extension');
        if (_takingOverPhone) {
          techDetails.add('• Taking Over Existing Phone Number');
          if (_oldEmployeePhoneController.text.isNotEmpty) {
            techDetails.add('  Previous: ${_oldEmployeePhoneController.text}');
          }
        }
        if (_clubComputerController.text.isNotEmpty) {
          techDetails.add('• Computer: ${_clubComputerController.text}');
        }
        if (_otherTechNotesController.text.isNotEmpty) {
          techDetails.add('• Other Notes: ${_otherTechNotesController.text}');
        }

        if (techDetails.isNotEmpty) {
          notes =
              'Auto-created from Add Employee form\n\nTech Setup Required:\n${techDetails.join('\n')}';
        }
      }

      // Build search index
      final searchIndex = HrCard.buildSearchIndex(
        employeeName: displayName,
        email: email,
        position: _selectedJobTitle,
        club: null,
        // TODO: Add club field to employee form
        wageSummary: null,
        // TODO: Add wage field to employee form
        notes: notes,
        supervisorEmail: null,
      );

      final hrCard = HrCard(
        id: '',
        // Will be generated by Firestore
        type: 'new_hire',
        status: 'new_hire',
        employeeId: employeeId,
        employeeName: displayName,
        employeeEmail: email,
        createdByUserId: currentUserId,
        assignees: const [],
        club: null,
        // TODO: Add club field to employee form
        position: _selectedJobTitle,
        effectiveDate: _selectedHireDate != null
            ? DateFormat('yyyy-MM-dd').format(_selectedHireDate!)
            : null,
        wageSummary: null,
        // TODO: Add wage field to employee form
        membershipEligible: false,
        // TODO: Add to employee form
        supervisorEmail: null,
        // TODO: Add to employee form
        shifts: null,
        keysIssued: _keysIssued,
        needsSignature: false,
        // TODO: Add to employee form if needed
        techRequest: _newTechRequest,
        notes: notes,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
        activityCount: 0,
        commentCount: 0,
        searchIndex: searchIndex,
      );

      final hrService = HrBoardService();
      await hrService.createCard(hrCard);

      // TODO: Send HR notification here
      print('✅ HR Board card created for new hire: $displayName');
    } catch (e) {
      print('❌ Failed to create HR Board card: $e');
      // Don't throw - we don't want HR card creation to block employee creation
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _firstNameController.clear();
    _lastNameController.clear();
    _emailController.clear();
    _phoneController.clear();
    _employeeNumberController.clear();
    _elevatePhoneController.clear();
    _elevateExtensionController.clear();
    _oldEmployeePhoneController.clear();
    _clubComputerController.clear();
    _otherTechNotesController.clear();
    _selectedJobTitle = null;
    _selectedBenefitTier = null;
    _selectedDob = null;
    _selectedHireDate = null;
    _isAdmin = false;
    _isActive = true;
    _managerForms = false;
    _isFloater = false;
    _keysIssued = false;
    _newTechRequest = false;
    _needsEmailSignature = false;
    _needsComputerLogin = false;
    _needsAbcAccess = false;
    _needsAbcBooking = false;
    _needsPhoneNumber = false;
    _takingOverPhone = false;
    _profilePictureUrl = null;
    _selectedImage = null;
    _showUploadOption = false;
    _isDuplicateEmail = false;
    _isCheckingEmail = false;
    _isUploadingImage = false;
    _isInstructor = false;
    _selectedClassNames = [];
    _sendWelcomeEmail = true;
    _sendCPREmail = true; // Reset CPR email toggle
  }
}
