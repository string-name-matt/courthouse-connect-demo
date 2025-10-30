import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ManageInstructorClassesDialog extends ConsumerStatefulWidget {
  final String instructorId;
  final String instructorEmail;
  final List<dynamic> currentClasses;

  final void Function(String email, List<String> updatedClasses)?
      onClassesUpdated;

  const ManageInstructorClassesDialog({
    Key? key,
    required this.instructorId,
    required this.instructorEmail,
    required this.currentClasses,
    this.onClassesUpdated,
  }) : super(key: key);

  @override
  ConsumerState<ManageInstructorClassesDialog> createState() =>
      _ManageInstructorClassesDialogState();
}

class _ManageInstructorClassesDialogState
    extends ConsumerState<ManageInstructorClassesDialog> {
  List<Map<String, dynamic>> _allClasses = [];
  List<String> _selectedClasses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchClasses();
  }

  Future<void> _fetchClasses() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('classes')
          .get();

      final classes = snap.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
        };
      }).toList();

      setState(() {
        _allClasses = classes;
        _selectedClasses =
            widget.currentClasses.map((e) => e.toString()).toList();
        _loading = false;
      });
    } catch (e) {
      print('❌ Error fetching classes: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  /// Save changes to Firestore
  Future<void> _updateInstructorClasses() async {
    try {
      final batch = FirebaseFirestore.instance.batch();

      // Update the user's classesTaught field
      final docRef = FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('authorized_users')
          .doc(widget.instructorEmail);

      batch.update(docRef, {
        'classesTaught': _selectedClasses,
        'isInstructor': _selectedClasses.isNotEmpty,
      });

      // Determine added and removed classes
      final originalClasses =
          widget.currentClasses.map((e) => e.toString()).toList();
      final addedClasses = _selectedClasses
          .where((cls) => !originalClasses.contains(cls))
          .toList();
      final removedClasses = originalClasses
          .where((cls) => !_selectedClasses.contains(cls))
          .toList();

      // Update the instructors field in the classes collection for added classes
      for (var className in addedClasses) {
        final classQuery = await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('classes')
            .where("name", isEqualTo: className)
            .get();

        if (classQuery.docs.isNotEmpty) {
          final classRef = classQuery.docs.first.reference;
          batch.update(classRef, {
            "instructors": FieldValue.arrayUnion([widget.instructorEmail])
          });
          print('Added ${widget.instructorEmail} to class $className');
        } else {
          print('Class $className not found in Firestore');
        }
      }

      // Update the instructors field in the classes collection for removed classes
      for (var className in removedClasses) {
        final classQuery = await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('classes')
            .where("name", isEqualTo: className)
            .get();

        if (classQuery.docs.isNotEmpty) {
          final classRef = classQuery.docs.first.reference;
          batch.update(classRef, {
            "instructors": FieldValue.arrayRemove([widget.instructorEmail])
          });
          print('Removed ${widget.instructorEmail} from class $className');
        } else {
          print('Class $className not found in Firestore');
        }
      }

      // Commit the batch
      await batch.commit();
      print('Batch commit successful');

      // Trigger the callback to update parent state in memory
      widget.onClassesUpdated?.call(widget.instructorEmail, _selectedClasses);

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Classes updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error updating instructor classes: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating classes: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 500,
        height: 800,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _loading
              ? const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Manage Classes for ${widget.instructorEmail}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: _allClasses.length,
                        itemBuilder: (context, index) {
                          final cls = _allClasses[index];
                          final className = cls['name'];
                          final isSelected =
                              _selectedClasses.contains(className);

                          return CheckboxListTile(
                            value: isSelected,
                            title: Text(className),
                            onChanged: (checked) {
                              setState(() {
                                if (checked ?? false) {
                                  // Add to selected classes
                                  _selectedClasses.add(className);
                                } else {
                                  // Remove from selected classes
                                  _selectedClasses.remove(className);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _updateInstructorClasses,
                          child: const Text('Save Changes',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
