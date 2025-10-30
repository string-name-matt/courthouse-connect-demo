import 'dart:io' as io;
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img; // ✅ Added for conversion
import 'package:image_picker/image_picker.dart';

import '../providers/form_state_provider.dart';

class ImageQuestionWidget extends ConsumerStatefulWidget {
  final int questionId;
  final String questionText;
  final Function(dynamic) onChanged;
  final dynamic value;

  const ImageQuestionWidget({
    Key? key,
    required this.questionId,
    required this.questionText,
    required this.onChanged,
    this.value,
  }) : super(key: key);

  @override
  ConsumerState<ImageQuestionWidget> createState() =>
      _ImageQuestionWidgetState();
}

class _ImageQuestionWidgetState extends ConsumerState<ImageQuestionWidget> {
  Uint8List? _webImageBytes;
  io.File? _mobileImageFile;

  @override
  void initState() {
    super.initState();
    final initialValue = widget.value;

    if (kIsWeb && initialValue is Uint8List) {
      _webImageBytes = initialValue;
    } else if (!kIsWeb && initialValue is io.File) {
      _mobileImageFile = initialValue;
    }
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile == null) return;

      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('maintenance_uploads')
          .child(fileName);

      String imageUrl;

      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();

        // ✅ Basic content-type safety for Web
        final metadata = SettableMetadata(contentType: 'image/jpeg');

        await storageRef.putData(bytes, metadata);
        imageUrl = await storageRef.getDownloadURL();

        setState(() {
          _webImageBytes = bytes;
          _mobileImageFile = null;
        });
      } else {
        final file = io.File(pickedFile.path);
        final originalBytes = await file.readAsBytes();

        // ✅ Convert to JPEG to avoid HEIC or PNG issues
        final decoded = img.decodeImage(originalBytes);
        if (decoded == null) throw Exception("Could not decode image");

        final jpegBytes = Uint8List.fromList(img.encodeJpg(decoded));
        final metadata = SettableMetadata(contentType: 'image/jpeg');

        await storageRef.putData(jpegBytes, metadata);
        imageUrl = await storageRef.getDownloadURL();

        setState(() {
          _mobileImageFile = file;
          _webImageBytes = null;
        });
      }

      ref.read(formStateProvider.notifier).updateError(widget.questionId, null);
      widget.onChanged(imageUrl); // ✅ Save only the final URL
    } catch (e) {
      debugPrint('❌ Image upload error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error uploading image: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final errorText = ref.watch(formStateProvider).errors[widget.questionId];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.questionText),
        const SizedBox(height: 6),
        InkWell(
          onTap: _pickImage,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(8),
              color: Colors.grey.shade100,
            ),
            child: _buildImagePreview(),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              errorText,
              style: const TextStyle(color: Colors.red),
            ),
          ),
      ],
    );
  }

  Widget _buildImagePreview() {
    if (kIsWeb && _webImageBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.memory(
          _webImageBytes!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    } else if (!kIsWeb && _mobileImageFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.file(
          _mobileImageFile!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        ),
      );
    } else {
      return const Center(child: Text('Tap to upload an image'));
    }
  }
}
