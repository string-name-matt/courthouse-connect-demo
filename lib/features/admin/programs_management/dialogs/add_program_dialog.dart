import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../utils/utils.dart';
import '../services/program_services.dart';

class AddProgramDialog extends StatefulWidget {
  final WidgetRef ref;

  const AddProgramDialog({Key? key, required this.ref}) : super(key: key);

  @override
  _AddProgramDialogState createState() => _AddProgramDialogState();
}

class _AddProgramDialogState extends State<AddProgramDialog> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  File? _imageFile;
  Uint8List? _webImageBytes;
  final Map<String, bool> _featureToggles = {
    'Teams/Groups': true,
    'Schedules': true,
    'Participants': true,
    'Instructors': true,
    'Events': true,
  };

  final Map<String, String> _featureDescriptions = {
    'Teams/Groups': 'Enable team or group management for this program.',
    'Schedules': 'Allow the creation of schedules for classes or events.',
    'Participants': 'Manage participants for this program.',
    'Instructors': 'Add or assign instructors to this program.',
    'Events': 'Enable event management features.',
  };

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      if (kIsWeb) {
        // For web, use image bytes
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _imageFile = null;
          _webImageBytes = bytes;
        });
      } else {
        // For mobile and desktop
        setState(() {
          _imageFile = File(pickedFile.path);
          _webImageBytes = null;
        });
      }
    }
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Title
                Text(
                  'Add Program',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                // Image Uploader
                Padding(
                  padding: const EdgeInsets.only(left: 40, right: 40),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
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
                          : Container(
                        height: 250,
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
                  padding: const EdgeInsets.only(left: 60, right: 60),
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
                  padding: const EdgeInsets.only(left: 60, right: 60),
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
                  padding: const EdgeInsets.only(left: 40, right: 40),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Features',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ..._featureToggles.keys.map((feature) {
                        return Row(
                          children: [
                            Expanded(
                              child: SwitchListTile(
                                activeColor: Colors.blueGrey,
                                title: Text(feature),
                                value: _featureToggles[feature]!,
                                onChanged: (value) {
                                  setState(() {
                                    _featureToggles[feature] = value;
                                  });
                                },
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.info_outline, color: Colors.blueGrey),
                              tooltip: _featureDescriptions[feature],
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    title: Text(feature),
                                    content: Text(_featureDescriptions[feature] ?? 'No description available.'),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(context).pop(),
                                        child: const Text('Close'),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        );
                      }).toList(),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel', style: TextStyle(color: Colors.red),),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () async {
                        if (_formKey.currentState!.validate()) {
                          final imageUrl = await uploadImage(_imageFile, _webImageBytes); // Use the shared service
                          await addProgram(
                            widget.ref,
                            context,
                            _nameController.text,
                            _descriptionController.text,
                            imageUrl,
                            _featureToggles.entries.where((entry) => entry.value).map((entry) => entry.key).toList(), // Only enabled features
                          );
                          Navigator.of(context).pop();
                        }
                      },
                      child: const Text('Save', style: TextStyle(color: Colors.blueGrey),),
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
