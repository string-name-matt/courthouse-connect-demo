import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:multi_select_flutter/multi_select_flutter.dart';

import '../../../utils/utils.dart';
import '../providers/class_provider.dart';

class AddClassDialog extends ConsumerStatefulWidget {
  const AddClassDialog({Key? key}) : super(key: key);

  @override
  _AddClassDialogState createState() => _AddClassDialogState();
}

class _AddClassDialogState extends ConsumerState<AddClassDialog> {
  final _formKey = GlobalKey<FormState>();

  String className = '';
  List<String> selectedLocations = [];
  List<String> selectedInstructors = [];
  String classDescription = '';
  String? classLogoUrl;

  List<String> locations = [];
  List<Map<String, String>> instructors = [];
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _fetchLocations();
      _fetchInstructors();
      _initialized = true;
    }
  }

  Future<void> _fetchLocations() async {
    final businessId = await getCurrentUserBusinessId(ref);
    if (businessId == null) return;
    final snapshot = await FirebaseFirestore.instance
        .collection('locations')
        .where('businessId', isEqualTo: businessId)
        .get();
    setState(() {
      locations = snapshot.docs.map((doc) => doc['name'].toString()).toList();
    });
  }

  Future<void> _fetchInstructors() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc(
            'courthouse_club_fitness') // Replace with dynamic business id in production
        .collection('authorized_users')
        .where('isInstructor', isEqualTo: true)
        .get();
    setState(() {
      instructors = snapshot.docs.map((doc) {
        return {
          "name": "${doc['firstName']} ${doc['lastName']}",
          "email": doc['email'].toString()
        };
      }).toList();
    });
  }

  Future<void> _uploadLogo() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    final storageRef = FirebaseStorage.instance
        .ref()
        .child('class_logos/${DateTime.now().millisecondsSinceEpoch}.png');

    if (kIsWeb) {
      final bytes = await image.readAsBytes();
      UploadTask uploadTask = storageRef.putData(bytes);
      TaskSnapshot snapshot = await uploadTask;
      final url = await snapshot.ref.getDownloadURL();
      setState(() => classLogoUrl = url);
    } else {
      File file = File(image.path);
      UploadTask uploadTask = storageRef.putFile(file);
      TaskSnapshot snapshot = await uploadTask;
      final url = await snapshot.ref.getDownloadURL();
      setState(() => classLogoUrl = url);
    }
  }

  /// A premium-styled logo upload area with subtle borders and rounded corners.
  Widget _buildLogoUploadArea() {
    return InkWell(
      onTap: _uploadLogo,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 150,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(12),
        ),
        child: classLogoUrl != null
            ? ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  classLogoUrl!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),
              )
            : const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.upload_file,
                    size: 40,
                    color: Colors.blueGrey,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap to Upload Class Logo',
                    style: TextStyle(
                      color: Colors.blueGrey,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  )
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 10,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Add New Class',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Class Name',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    onChanged: (value) => className = value,
                    validator: (value) => value == null || value.isEmpty
                        ? 'Enter class name'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Class Description',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                    ),
                    maxLines: 5,
                    onChanged: (value) => classDescription = value,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Class Logo',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  _buildLogoUploadArea(),
                  const SizedBox(height: 20),
                  MultiSelectDialogField(
                    dialogHeight: 300,
                    dialogWidth: 400,
                    items: locations
                        .map((loc) => MultiSelectItem(loc, loc))
                        .toList(),
                    title: const Text("Select Locations"),
                    buttonText: const Text("Choose Locations"),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    buttonIcon: const Icon(Icons.arrow_drop_down),
                    onConfirm: (values) {
                      setState(() => selectedLocations = values.cast<String>());
                    },
                    validator: (values) => values == null || values.isEmpty
                        ? 'Select at least one location'
                        : null,
                  ),
                  const SizedBox(height: 20),
                  MultiSelectDialogField(
                    dialogHeight: 300,
                    dialogWidth: 400,
                    items: instructors
                        .map((inst) =>
                            MultiSelectItem(inst['email']!, inst['name']!))
                        .toList(),
                    title:
                        const Text("Select Certified Instructors (Optional)"),
                    buttonText: const Text("Choose Instructors"),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    buttonIcon: const Icon(Icons.arrow_drop_down),
                    onConfirm: (values) {
                      setState(
                          () => selectedInstructors = values.cast<String>());
                    },
                  ),
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            try {
                              await ref
                                  .read(classNotifierProvider.notifier)
                                  .addClass(
                                    name: className,
                                    description: classDescription,
                                    locations: selectedLocations,
                                    instructors: selectedInstructors,
                                    classLogoUrl: classLogoUrl ?? '',
                                  );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Class added successfully!"),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              Navigator.pop(context);
                            } catch (e) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                      "Failed to add class: ${e.toString()}"),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          }
                        },
                        child: const Text('Create Class',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
