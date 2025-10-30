import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../utils/utils.dart';
import '../models/program_model.dart';
import '../services/program_services.dart';

class EditProgramDialog extends StatefulWidget {
  final WidgetRef ref;
  final ProgramModel program;

  const EditProgramDialog({Key? key, required this.ref, required this.program})
      : super(key: key);

  @override
  _EditProgramDialogState createState() => _EditProgramDialogState();
}

class _EditProgramDialogState extends State<EditProgramDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late ProgramModel _localProgram;
  File? _imageFile; // For mobile/desktop
  Uint8List? _webImageBytes; // For web
  String? _imageUrl;
  bool _isEdited = false;
  final Map<String, bool> _featureToggles = {};

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.program.name);
    _descriptionController =
        TextEditingController(text: widget.program.description);
    _imageUrl = widget.program.imageUrl;

    // Initialize feature toggles with current program features
    for (var feature in [
      'Teams/Groups',
      'Schedules',
      'Participants',
      'Instructors',
      'Events'
    ]) {
      _featureToggles[feature] = widget.program.features.contains(feature);
    }

    // Create a local copy of the program
    _localProgram = widget.program;
  }

  void _markAsEdited() {
    setState(() {
      _isEdited = true;
    });
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      if (kIsWeb) {
        // For web, use image bytes
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _webImageBytes = bytes;
          _imageFile = null;
          _markAsEdited();
        });
      } else {
        // For mobile and desktop
        setState(() {
          _imageFile = File(pickedFile.path);
          _webImageBytes = null;
          _markAsEdited();
        });
      }
    }
  }

  Future<void> _deleteOldImage(String? oldImageUrl) async {
    if (oldImageUrl != null && oldImageUrl.isNotEmpty) {
      try {
        final storageRef = FirebaseStorage.instance.refFromURL(oldImageUrl);
        await storageRef.delete();
      } catch (_) {
        // Handle error silently
      }
    }
  }

  Future<String?> _uploadImage() async {
    if (_imageFile != null || _webImageBytes != null) {
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('program_images/${DateTime.now().millisecondsSinceEpoch}');
      if (kIsWeb && _webImageBytes != null) {
        // For web
        final uploadTask = await storageRef.putData(_webImageBytes!);
        return await uploadTask.ref.getDownloadURL();
      } else if (_imageFile != null) {
        // For mobile/desktop
        final uploadTask = await storageRef.putFile(_imageFile!);
        return await uploadTask.ref.getDownloadURL();
      }
    }
    return _imageUrl;
  }

  @override
  Widget build(BuildContext context) {
    final isMobileView = isMobile(context);
    final isTabletView = isTablet(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: isMobileView
            ? double.infinity
            : isTabletView
                ? 500
                : 700, // Adjust width for desktop
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            onChanged: _markAsEdited,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Text(
                  'Edit Program',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                // Image Uploader
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Tooltip(
                    message: "Update program logo",
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: _webImageBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                _webImageBytes!,
                                height: 200,
                                fit: BoxFit.cover,
                              ),
                            )
                          : _imageFile != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    _imageFile!,
                                    height: 200,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : _imageUrl != null && _imageUrl!.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: CachedNetworkImage(
                                        imageUrl: _imageUrl!,
                                        height: 200,
                                        fit: BoxFit.contain,
                                        placeholder: (context, url) =>
                                            Container(
                                          height: 200,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[200],
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: const Center(
                                            child: CircularProgressIndicator(),
                                          ),
                                        ),
                                        errorWidget: (context, url, error) =>
                                            Container(
                                          height: 200,
                                          decoration: BoxDecoration(
                                            color: Colors.grey[200],
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border:
                                                Border.all(color: Colors.grey),
                                          ),
                                          child: const Center(
                                            child: Text(
                                              'Image failed to load',
                                              style:
                                                  TextStyle(color: Colors.grey),
                                            ),
                                          ),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      height: 200,
                                      decoration: BoxDecoration(
                                        color: Colors.grey[200],
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.grey),
                                      ),
                                      child: const Center(
                                        child: Text(
                                          'Tap to upload image',
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      ),
                                    ),
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                // Program Name Field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Program Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => value == null || value.isEmpty
                        ? 'Program name is required'
                        : null,
                  ),
                ),
                const SizedBox(height: 20),
                // Description Field
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: TextFormField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 4,
                  ),
                ),
                const SizedBox(height: 20),
                // Feature Toggles
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Features',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                      ),
                      const SizedBox(height: 10),
                      ..._featureToggles.keys.map((feature) {
                        return SwitchListTile(
                          activeColor: Colors.blueGrey,
                          title: Text(feature),
                          value: _featureToggles[feature]!,
                          onChanged: (value) {
                            setState(() {
                              _featureToggles[feature] = value;
                              _markAsEdited();
                            });
                          },
                        );
                      }).toList(),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Cancel Button
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: Colors.blueGrey),
                      ),
                    ),
                    // Save Button
                    if (_isEdited)
                      ElevatedButton(
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            if (_imageFile != null || _webImageBytes != null) {
                              await _deleteOldImage(_imageUrl);
                            }
                            _imageUrl = await _uploadImage();

                            await updateProgram(
                              widget.ref,
                              context,
                              _localProgram.id,
                              _nameController.text,
                              _descriptionController.text,
                              _imageUrl,
                              _featureToggles.entries
                                  .where((entry) => entry.value)
                                  .map((entry) => entry.key)
                                  .toList(),
                            );

                            if (mounted) {
                              Navigator.of(context).pop();
                            }
                          }
                        },
                        child: const Text('Save Changes'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
