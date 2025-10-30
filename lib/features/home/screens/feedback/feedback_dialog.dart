import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'dart:io';

import '../../../../models/user_model.dart';
import '../../../authentication/providers/user_provider.dart';

class FeedbackDialog extends ConsumerStatefulWidget {
  const FeedbackDialog({Key? key}) : super(key: key); // Added const constructor

  @override
  _FeedbackDialogState createState() => _FeedbackDialogState();
}

class _FeedbackDialogState extends ConsumerState<FeedbackDialog> {
  final _feedbackController = TextEditingController();
  String? _selectedFeedbackType;
  bool _isLoading = false;
  List<XFile> _attachedImages = [];
  final ImagePicker _picker = ImagePicker();

  @override
  Widget build(BuildContext context) {
    // Using LayoutBuilder to make the dialog responsive
    return LayoutBuilder(
      builder: (context, constraints) {
        // Use a more compact padding on smaller screens
        final isNarrow = constraints.maxWidth < 650;
        final padding = isNarrow ? 24.0 : 40.0;

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16), // Slightly larger radius
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 850,
            ),
            // Added a scroll view to prevent overflow on small screens
            child: SingleChildScrollView(
              child: Padding(
                padding: EdgeInsets.all(padding),
                child: AdaptiveFeedbackLayout(
                  isNarrow: isNarrow,
                  feedbackController: _feedbackController,
                  selectedFeedbackType: _selectedFeedbackType,
                  onTypeChanged: (value) {
                    setState(() {
                      _selectedFeedbackType = value;
                    });
                  },
                  onSubmit: () => _submitFeedback(ref.watch(userDataProvider)),
                  isLoading: _isLoading,
                  attachedImages: _attachedImages,
                  onAddImage: _addImage,
                  onRemoveImage: _removeImage,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _addImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _attachedImages.add(image);
      });
    }
  }

  void _removeImage(int index) {
    setState(() {
      _attachedImages.removeAt(index);
    });
  }

  Future<List<String>> _uploadImages() async {
    List<String> downloadUrls = [];
    
    for (int i = 0; i < _attachedImages.length; i++) {
      final file = File(_attachedImages[i].path);
      final fileName = 'feedback_${DateTime.now().millisecondsSinceEpoch}_$i.jpg';
      
      try {
        final ref = FirebaseStorage.instance
            .ref()
            .child('feedback_attachments')
            .child(fileName);
        
        await ref.putFile(file);
        final downloadUrl = await ref.getDownloadURL();
        downloadUrls.add(downloadUrl);
      } catch (e) {
        print('Error uploading image $i: $e');
      }
    }
    
    return downloadUrls;
  }

  Future<void> _submitFeedback(
      AsyncValue<UserModel?> userDataAsyncValue) async {
    if (_selectedFeedbackType == null || _feedbackController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              "Please select a feedback type and fill out the description."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true; // Start loading
    });

    try {
      if (userDataAsyncValue.hasValue && userDataAsyncValue.value != null) {
        final userData = userDataAsyncValue.value!;
        
        List<String> imageUrls = [];
        if (_attachedImages.isNotEmpty) {
          imageUrls = await _uploadImages();
        }
        
        await FirebaseFirestore.instance
            .collection("businesses/courthouse_club_fitness/feedback")
            .add({
          "type": _selectedFeedbackType,
          "description": _feedbackController.text,
          "user": userData.email,
          "timestamp": FieldValue.serverTimestamp(),
          "attachments": imageUrls,
        });

        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Thank you for your feedback!"),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception("User data not available.");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("An error occurred: ${e.toString()}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false; // Stop loading
        });
      }
    }
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }
}

// NEW WIDGET: Handles the adaptive layout logic
class AdaptiveFeedbackLayout extends StatelessWidget {
  const AdaptiveFeedbackLayout({
    Key? key,
    required this.isNarrow,
    required this.feedbackController,
    this.selectedFeedbackType,
    required this.onTypeChanged,
    required this.onSubmit,
    required this.isLoading,
    required this.attachedImages,
    required this.onAddImage,
    required this.onRemoveImage,
  }) : super(key: key);

  final bool isNarrow;
  final TextEditingController feedbackController;
  final String? selectedFeedbackType;
  final ValueChanged<String?> onTypeChanged;
  final VoidCallback onSubmit;
  final bool isLoading;
  final List<XFile> attachedImages;
  final VoidCallback onAddImage;
  final Function(int) onRemoveImage;

  @override
  Widget build(BuildContext context) {
    final header = _buildHeader(context);
    final form = _buildForm(context);

    if (isNarrow) {
      // Simple column layout for narrow screens
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [header, const SizedBox(height: 32), form],
      );
    }

    // Two-column layout for wider screens
    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: header),
          const SizedBox(width: 40),
          Expanded(
            flex: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: form,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.rate_review_outlined,
                color: Colors.blueGrey[700], size: 28),
            const SizedBox(width: 12),
            const Text(
              "We Value Your Feedback!",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Color(0xFF37474F), // Darker Blue Grey
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          "Help us improve by sharing your thoughts. Whether it's a bug, feature request, or suggestion, your input helps us make this as helpful as possible for Courthouse employees!",
          style: TextStyle(color: Colors.blueGrey, fontSize: 15, height: 1.5),
        ),
      ],
    );
  }

  Widget _buildForm(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DropdownButtonFormField<String>(
          value: selectedFeedbackType,
          decoration: _inputDecoration("Feedback Type"),
          style: const TextStyle(color: Colors.black87, fontSize: 16),
          icon: const Icon(Icons.arrow_drop_down, color: Colors.blueGrey),
          items: const [
            DropdownMenuItem(value: "Bug", child: Text("Bug Report")),
            DropdownMenuItem(
                value: "Feedback", child: Text("General Feedback")),
            DropdownMenuItem(
                value: "Feature Request", child: Text("Feature Request")),
            DropdownMenuItem(value: "Other", child: Text("Other")),
          ],
          onChanged: onTypeChanged,
        ),
        const SizedBox(height: 20),
        TextField(
          controller: feedbackController,
          decoration: _inputDecoration("Let us know what's on your mind..."),
          maxLines: 8,
          style: const TextStyle(color: Colors.black87, fontSize: 16),
        ),
        const SizedBox(height: 20),
        _buildAttachmentsSection(),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                "Cancel",
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blueGrey[700],
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: onSubmit,
              icon: isLoading
                  ? Container(
                      width: 20,
                      height: 20,
                      padding: const EdgeInsets.all(2.0),
                      child: const CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.send, color: Colors.white, size: 18),
              label: const Text(
                "Submit",
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Helper for consistent styling
  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: Colors.blueGrey,
        fontWeight: FontWeight.bold,
      ),
      filled: true,
      fillColor: Colors.grey[50],
      // Lighter fill
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8.0),
        borderSide: const BorderSide(color: Colors.blueGrey, width: 2.0),
      ),
    );
  }

  Widget _buildAttachmentsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.attach_file, color: Colors.blueGrey[600], size: 18),
            const SizedBox(width: 8),
            const Text(
              "Attachments (Optional)",
              style: TextStyle(
                color: Colors.blueGrey,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
            const Spacer(),
            if (attachedImages.length < 3)
              TextButton.icon(
                onPressed: onAddImage,
                icon: const Icon(Icons.add_photo_alternate, size: 18),
                label: const Text("Add Photo"),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.blueGrey[700],
                  textStyle: const TextStyle(fontSize: 14),
                ),
              ),
          ],
        ),
        if (attachedImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              border: Border.all(color: Colors.grey[300]!),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: attachedImages.asMap().entries.map((entry) {
                final index = entry.key;
                final image = entry.value;
                return Stack(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(image.path),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.close, color: Colors.white, size: 16),
                          onPressed: () => onRemoveImage(index),
                          padding: const EdgeInsets.all(4),
                          constraints: const BoxConstraints(
                            minWidth: 24,
                            minHeight: 24,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
        if (attachedImages.length >= 3)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              "Maximum 3 images allowed",
              style: TextStyle(
                color: Colors.orange[700],
                fontSize: 12,
              ),
            ),
          ),
      ],
    );
  }
}
