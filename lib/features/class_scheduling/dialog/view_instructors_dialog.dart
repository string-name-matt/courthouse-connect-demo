import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'manage_instructors_dialog.dart';

class ViewInstructorsDialog extends ConsumerStatefulWidget {
  const ViewInstructorsDialog({Key? key}) : super(key: key);

  @override
  ConsumerState<ViewInstructorsDialog> createState() =>
      _ViewInstructorsDialogState();
}

class _ViewInstructorsDialogState extends ConsumerState<ViewInstructorsDialog> {
  List<Map<String, dynamic>> _allInstructors = [];
  List<Map<String, dynamic>> _filteredInstructors = [];
  List<Map<String, dynamic>> _allClasses = [];

  String _searchQuery = '';
  String _selectedClass = 'All'; // “All” means no class-based filtering

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      // 1) Fetch all instructors
      final instructorSnap = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness') // Make dynamic if needed
          .collection('authorized_users')
          .where('isInstructor', isEqualTo: true)
          .get();

      // Convert each doc into a map
      final instructors = instructorSnap.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'firstName': data['firstName'] ?? '',
          'lastName': data['lastName'] ?? '',
          'email': data['email'] ?? '',
          'classesTaught':
              (data['classesTaught'] ?? <dynamic>[]) as List<dynamic>,
        };
      }).toList();

      // 2) Fetch all classes (for the dropdown filter)
      final classSnap = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness') // Make dynamic if needed
          .collection('classes')
          .get();

      final classes = classSnap.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': data['name'] ?? '',
        };
      }).toList();

      setState(() {
        _allInstructors = instructors;
        _filteredInstructors = instructors; // Initially same
        _allClasses = classes;
        _isLoading = false;
      });
    } catch (e) {
      print('❌ Error fetching instructors or classes: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Filter logic based on text query and class filter
  void _applyFilters() {
    // 1) Base list is all
    List<Map<String, dynamic>> filtered = [..._allInstructors];

    // 2) Filter by search query (first/last name, ignoring case)
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((instructor) {
        final fullName = '${instructor['firstName']} ${instructor['lastName']}'
            .toLowerCase();
        return fullName.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // 3) Filter by selected class
    if (_selectedClass != 'All') {
      filtered = filtered.where((instructor) {
        final classesTaught =
            instructor['classesTaught'].map((e) => e.toString()).toList();
        return classesTaught.contains(_selectedClass);
      }).toList();
    }

    setState(() => _filteredInstructors = filtered);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 600,
        height: 800,
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _isLoading
              ? const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Title
                    const Text(
                      'Instructors',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),

                    // Search + Class Dropdown in a row
                    Row(
                      children: [
                        // Search Field
                        Expanded(
                          flex: 2,
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search by name...',
                              prefixIcon: const Icon(Icons.search),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 0,
                                horizontal: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            onChanged: (val) {
                              _searchQuery = val;
                              _applyFilters();
                            },
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Class Filter Dropdown
                        Expanded(
                          flex: 1,
                          child: DropdownButtonFormField<String>(
                            value: _selectedClass,
                            decoration: InputDecoration(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide:
                                    BorderSide(color: Colors.grey.shade300),
                              ),
                            ),
                            items: [
                              const DropdownMenuItem<String>(
                                value: 'All',
                                child: Text('All Classes'),
                              ),
                              ..._allClasses.map((cls) {
                                return DropdownMenuItem<String>(
                                  value: cls['name'],
                                  child: Text(cls['name']),
                                );
                              }).toList(),
                            ],
                            onChanged: (val) {
                              if (val == null) return;
                              _selectedClass = val;
                              _applyFilters();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Results List
                    Expanded(
                      child: _filteredInstructors.isEmpty
                          ? const Center(
                              child: Text('No matching instructors found.'),
                            )
                          : ListView.builder(
                              itemCount: _filteredInstructors.length,
                              itemBuilder: (context, index) {
                                final instructor = _filteredInstructors[index];
                                final fullName =
                                    '${instructor['firstName']} ${instructor['lastName']}';
                                final email = instructor['email'];
                                final classesTaught =
                                    instructor['classesTaught'];

                                return Card(
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  elevation: 2,
                                  child: ListTile(
                                    title: Text(
                                      fullName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          email,
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Classes: ${classesTaught.join(', ')}',
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.blueGrey.shade700,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.blueGrey),
                                      tooltip: 'Manage Classes',
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (context) =>
                                              ManageInstructorClassesDialog(
                                            instructorId: instructor['id'],
                                            instructorEmail:
                                                instructor['email'],
                                            currentClasses:
                                                instructor['classesTaught'] ??
                                                    [],
                                            // Pass a callback:
                                            onClassesUpdated:
                                                (email, updatedClasses) {
                                              // 1) Find the instructor in _filteredInstructors and _allInstructors
                                              // 2) Update their 'classesTaught' with the new list
                                              setState(() {
                                                // Update in the main list
                                                for (var inst
                                                    in _allInstructors) {
                                                  if (inst['email'] == email) {
                                                    inst['classesTaught'] =
                                                        updatedClasses;
                                                    break;
                                                  }
                                                }
                                                // Also update in the filtered list
                                                for (var inst
                                                    in _filteredInstructors) {
                                                  if (inst['email'] == email) {
                                                    inst['classesTaught'] =
                                                        updatedClasses;
                                                    break;
                                                  }
                                                }
                                              });
                                            },
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),

                    // Actions
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
