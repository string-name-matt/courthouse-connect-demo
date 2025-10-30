part of 'add_employee_form.dart';

extension ImageUpload on _AddEmployeeFormState {
  /// Lets the user choose an image.
  /// - Mobile/Desktop: stores a File for later upload during Submit
  /// - Web: uploads immediately from in-memory bytes and stores the URL
  Future<void> _pickImage() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: kIsWeb, // only need bytes on web
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;

      if (kIsWeb) {
        if (file.bytes == null) {
          _toastError('Could not read image bytes.');
          return;
        }
        // Web: upload immediately (no persistent File available)
        await _uploadImageWeb(file);
      } else {
        final p = file.path;
        if (p == null) {
          _toastError('Could not read image path.');
          return;
        }
        setState(() {
          _selectedImage = File(p);
          _profilePictureUrl = null; // prefer newly selected local image
          _showUploadOption = true;
        });
      }
    } catch (e) {
      _toastError('Failed to pick image: $e');
    }
  }

  /// Clears any chosen or uploaded image from the form state.
  void _removeSelectedImage() {
    setState(() {
      _selectedImage = null;
      _profilePictureUrl = null;
    });
  }

  /// Call this from your submit flow AFTER you have the new employee UID.
  /// - If we already have a URL (e.g., uploaded on web), reuse it.
  /// - If we have a local File (mobile/desktop), upload now and return the URL.
  /// - If nothing is selected, return the existing `_profilePictureUrl` (may be null).
  Future<String?> _uploadProfileImageIfNeeded(String employeeUid) async {
    // Already have a web-uploaded or previously uploaded URL
    if (_selectedImage == null && _profilePictureUrl != null) {
      return _profilePictureUrl;
    }

    // Nothing to upload
    if (_selectedImage == null) return _profilePictureUrl;

    setState(() => _isUploadingImage = true);
    try {
      final filename = path.basename(_selectedImage!.path);
      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child(employeeUid)
          .child(filename);

      final task = ref.putFile(_selectedImage!);
      final snap = await task.whenComplete(() => null);
      final url = await snap.ref.getDownloadURL();

      if (!mounted) return url;
      setState(() {
        _profilePictureUrl = url;
      });
      return url;
    } catch (e) {
      _toastError('Failed to upload image: $e');
      return null;
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  /// Web-only immediate upload from bytes. Stores the URL in `_profilePictureUrl`.
  Future<void> _uploadImageWeb(PlatformFile file) async {
    if (file.bytes == null) return;

    setState(() => _isUploadingImage = true);
    try {
      final ts = DateTime.now().millisecondsSinceEpoch;
      final safeName = file.name.replaceAll('/', '_');
      final ref = FirebaseStorage.instance
          .ref()
          .child('profile_images')
          .child('temp')
          .child('${ts}_$safeName');

      final snap = await ref.putData(file.bytes!).whenComplete(() => null);
      final url = await snap.ref.getDownloadURL();

      if (!mounted) return;
      setState(() {
        _profilePictureUrl = url; // use this on submit
        _selectedImage = null; // web has no File
        _showUploadOption = true;
      });
    } catch (e) {
      _toastError('Failed to upload image: $e');
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  // Small helper for consistent error toasts.
  void _toastError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }
}
