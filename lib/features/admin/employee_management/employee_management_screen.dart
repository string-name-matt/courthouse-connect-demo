import 'dart:async';
import 'dart:math' as math;

import 'package:ch_connect/features/admin/employee_management/services/delete_employee_service.dart';
import 'package:ch_connect/features/admin/employee_management/services/employee_filter_service.dart';
import 'package:ch_connect/features/admin/employee_management/widgets/add_employee_dialog.dart';
import 'package:ch_connect/features/admin/employee_management/widgets/edit_employee_dialog.dart';
import 'package:ch_connect/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart'; // Added for DateFormat

import '../../../providers/job_titles_provider.dart';
import '../../authentication/providers/all_users_provider.dart';
import 'widgets/professional_report_dialog.dart';

class EmployeeManagementScreen extends ConsumerStatefulWidget {
  const EmployeeManagementScreen({Key? key}) : super(key: key);

  @override
  _EmployeeManagementScreenState createState() =>
      _EmployeeManagementScreenState();
}

enum LoadPhase {
  initial, // Show shimmer only
  computing, // Shimmer + partial UI after triggering compute
  done // Show final data
}

class _EmployeeManagementScreenState
    extends ConsumerState<EmployeeManagementScreen> {
  // Caching / Manual Refresh
  List<UserModel>? _cachedUserList;

  void _onManualRefresh() {
    ref.refresh(allUsersProvider);
    setState(() {
      _cachedUserList = null;
      _filteredUsers = null;
      _phase = LoadPhase.initial;
      _currentPage = 0;
    });
  }

  // Search & Filter State
  String searchQuery = '';
  String selectedDepartment = 'All Employees';
  String selectedBenefitTier = 'All Tiers';
  bool? isActiveOnly;
  String selectedEmployeeNumber = '';

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _employeeNumberController =
      TextEditingController();

  Timer? _empNumberDebounce;

  // Pagination
  final int _pageSize = 10;
  int _currentPage = 0;

  // Filtered Data & Phase
  List<UserModel>? _filteredUsers;
  LoadPhase _phase = LoadPhase.initial;

  // *** NEW: Sorting State ***
  int? _sortColumnIndex;
  bool _sortAscending = true;
  final List<String> sortFields = [
    'name',
    'jobTitle',
    'email',
    'phone',
    'benefitTier',
    'hireDate',
    'employeeNumber',
    'uid',
    'lastSignIn',
  ];

  // Lifecycle
  @override
  void dispose() {
    _empNumberDebounce?.cancel();
    _searchController.dispose();
    _employeeNumberController.dispose();
    super.dispose();
  }

  // Compute-based Filtering
  void _startFiltering(List<UserModel> userList) {
    if (_phase == LoadPhase.initial) {
      setState(() {
        _phase = LoadPhase.computing;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final filtered = await compute(filterUsersIsolate, {
          'userList': userList,
          'searchQuery': searchQuery,
          'selectedDepartment': selectedDepartment,
          'selectedBenefitTier': selectedBenefitTier,
          'isActiveOnly': isActiveOnly,
          'employeeNumberFilter': selectedEmployeeNumber,
        });

        if (mounted) {
          setState(() {
            _filteredUsers = filtered;
            _phase = LoadPhase.done;
          });
        }
      });
    }
  }

  DateTime _getDateTimeFromDynamic(dynamic value) {
    if (value == null) {
      return DateTime(0); // Default for null
    } else if (value is Timestamp) {
      return value.toDate(); // Convert Firestore Timestamp to DateTime
    } else if (value is DateTime) {
      return value; // Already a DateTime, no conversion needed
    } else if (value is String) {
      return DateTime.tryParse(value) ?? DateTime(0); // Attempt to parse String
    } else {
      return DateTime(0); // Fallback for unexpected types
    }
  }

  // Filter Callbacks
  void _onDepartmentChanged(String? newValue) {
    setState(() {
      selectedDepartment = newValue ?? 'All Employees';
      _filteredUsers = null;
      _phase = LoadPhase.initial;
      _currentPage = 0;
    });
  }

  void _onBenefitTierChanged(String? newValue) {
    setState(() {
      selectedBenefitTier = newValue ?? 'All Tiers';
      _filteredUsers = null;
      _phase = LoadPhase.initial;
      _currentPage = 0;
    });
  }

  void _onIsActiveChanged(bool? newValue) {
    setState(() {
      isActiveOnly = newValue;
      _filteredUsers = null;
      _phase = LoadPhase.initial;
      _currentPage = 0;
    });
  }

  void _onEmployeeNumberChanged(String value) {
    _empNumberDebounce?.cancel();
    _empNumberDebounce = Timer(const Duration(milliseconds: 300), () {
      setState(() {
        selectedEmployeeNumber = value;
        _filteredUsers = null;
        _phase = LoadPhase.initial;
        _currentPage = 0;
      });
    });
  }

  // *** NEW: Sorting Logic ***
  void _onSortColumn(int columnIndex, bool ascending) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _sortAscending = ascending;
    });

    if (_filteredUsers != null) {
      final field = sortFields[columnIndex];
      _filteredUsers!.sort((a, b) {
        int comparison;
        switch (field) {
          case 'name':
            String nameA = '${a.firstName} ${a.lastName}';
            String nameB = '${b.firstName} ${b.lastName}';
            comparison = nameA.compareTo(nameB);
            break;
          case 'jobTitle':
            comparison = a.jobTitle.compareTo(b.jobTitle);
            break;
          case 'email':
            comparison = a.email.compareTo(b.email);
            break;
          case 'phone':
            comparison = a.phone.compareTo(b.phone);
            break;
          case 'benefitTier':
            String tierA = a.benefitTier ?? '';
            String tierB = b.benefitTier ?? '';
            comparison = tierA.compareTo(tierB);
            break;
          case 'hireDate':
            DateTime dateA = a.hireDate != null
                ? DateFormat('M/d/yyyy').parse(a.hireDate!)
                : DateTime(0);
            DateTime dateB = b.hireDate != null
                ? DateFormat('M/d/yyyy').parse(b.hireDate!)
                : DateTime(0);
            comparison = dateA.compareTo(dateB);
            break;
          case 'employeeNumber':
            int numA = a.employeeNumber ?? 0;
            int numB = b.employeeNumber ?? 0;
            comparison = numA.compareTo(numB);
            break;
          case 'uid':
            String uidA = a.id ?? '';
            String uidB = b.id ?? '';
            comparison = uidA.compareTo(uidB);
            break;
          case 'lastSignIn':
            DateTime signInA = _getDateTimeFromDynamic(a.lastActiveTime);
            DateTime signInB = _getDateTimeFromDynamic(b.lastActiveTime);
            comparison = signInA.compareTo(signInB);
            break;
          default:
            comparison = 0;
        }
        return _sortAscending ? comparison : -comparison;
      });
    }
  }

  // Pagination
  int get totalPages {
    if (_filteredUsers == null || _filteredUsers!.isEmpty) return 1;
    return (_filteredUsers!.length / _pageSize).ceil();
  }

  List<UserModel> get currentPageItems {
    if (_filteredUsers == null) return [];
    final startIndex = _currentPage * _pageSize;
    final endIndex = math.min(startIndex + _pageSize, _filteredUsers!.length);
    return _filteredUsers!.sublist(startIndex, endIndex);
  }

  void _goToPreviousPage() {
    setState(() {
      if (_currentPage > 0) _currentPage--;
    });
  }

  void _goToNextPage() {
    setState(() {
      if (_currentPage < totalPages - 1) _currentPage++;
    });
  }

  // UI Building Methods
  bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  Widget _buildCommonUI(
      Widget listWidget, AsyncValue<List<String>> jobTitlesAsync) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isMobile(context))
            Row(children: _buildTopButtons())
          else
            Wrap(spacing: 8, runSpacing: 8, children: _buildTopButtons()),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildSearchField(),
              _buildDepartmentDropdown(jobTitlesAsync),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<bool>(
                  value: isActiveOnly,
                  decoration: const InputDecoration(
                    labelText: 'Active Status',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All')),
                    DropdownMenuItem(value: true, child: Text('Active Only')),
                    DropdownMenuItem(
                        value: false, child: Text('Inactive Only')),
                  ],
                  onChanged: _onIsActiveChanged,
                ),
              ),
              TextButton.icon(
                icon: const Icon(Icons.filter_list),
                label: const Text('More Filters'),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Additional Filters'),
                      content: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: _buildSecondRowFilters(),
                        ),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(child: listWidget),
        ],
      ),
    );
  }

  List<Widget> _buildTopButtons() {
    return [
      ElevatedButton.icon(
        onPressed: () => showAddEmployeeDialog(context),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add', style: TextStyle(color: Colors.white)),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
      ),
      const SizedBox(width: 12),
      ElevatedButton.icon(
        onPressed: _onManualRefresh,
        icon: const Icon(Icons.refresh, color: Colors.white),
        label: const Text('Refresh', style: TextStyle(color: Colors.white)),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        ),
      ),
      const SizedBox(width: 12),
      ElevatedButton.icon(
        onPressed: () {
          if (_cachedUserList != null && _filteredUsers != null) {
            showProfessionalReportDialog(
              context,
              _cachedUserList!,
              _filteredUsers!,
            );
          }
        },
        icon: const Icon(Icons.analytics, color: Colors.white),
        label: const Text('Reports', style: TextStyle(color: Colors.white)),
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          backgroundColor: Colors.purple[700],
        ),
      ),
    ];
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.only(top: 10.0, bottom: 5),
      child: SizedBox(
        width: 500,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                onSubmitted: (value) {
                  setState(() {
                    searchQuery = value;
                    _filteredUsers = null;
                    _phase = LoadPhase.initial;
                    _currentPage = 0;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Search employees...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () {
                setState(() {
                  searchQuery = _searchController.text;
                  _filteredUsers = null;
                  _phase = LoadPhase.initial;
                  _currentPage = 0;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDepartmentDropdown(AsyncValue<List<String>> jobTitlesAsync) {
    return jobTitlesAsync.when(
      data: (jobTitles) {
        final dropdownItems = ['All Employees', ...jobTitles];
        return DropdownButton<String>(
          value: selectedDepartment,
          items: dropdownItems
              .map((department) => DropdownMenuItem<String>(
                    value: department,
                    child: Text(department),
                  ))
              .toList(),
          onChanged: _onDepartmentChanged,
        );
      },
      loading: () => const CircularProgressIndicator(),
      error: (error, stack) => Text('Error: $error'),
    );
  }

  List<Widget> _buildSecondRowFilters() {
    return [
      SizedBox(
        width: 180,
        child: DropdownButtonFormField<String>(
          value: selectedBenefitTier,
          decoration: const InputDecoration(
            labelText: 'Benefit Tier',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: 'All Tiers', child: Text('All Tiers')),
            DropdownMenuItem(value: 'Tier 1', child: Text('Tier 1')),
            DropdownMenuItem(value: 'Tier 2', child: Text('Tier 2')),
            DropdownMenuItem(value: 'Tier 3', child: Text('Tier 3')),
          ],
          onChanged: _onBenefitTierChanged,
        ),
      ),
      Container(
        width: 180,
        child: DropdownButtonFormField<bool>(
          value: isActiveOnly,
          decoration: const InputDecoration(
            labelText: 'Active Status',
            border: OutlineInputBorder(),
          ),
          items: const [
            DropdownMenuItem(value: null, child: Text('All')),
            DropdownMenuItem(value: true, child: Text('Active Only')),
            DropdownMenuItem(value: false, child: Text('Inactive Only')),
          ],
          onChanged: _onIsActiveChanged,
        ),
      ),
      Container(
        width: 180,
        child: TextField(
          controller: _employeeNumberController,
          onChanged: _onEmployeeNumberChanged,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Employee #',
            border: OutlineInputBorder(),
          ),
        ),
      ),
    ];
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      itemCount: 10,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Row(
          children: List.generate(
            8,
            (_) => Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4.0),
                height: 20,
                color: Colors.grey[300],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmployeeTable(List<UserModel> pageItems) {
    return Padding(
      padding: const EdgeInsets.only(left: 30.0, top: 20),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: constraints.maxWidth),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: DataTable(
                        columnSpacing: 40,
                        horizontalMargin: 0,
                        headingRowColor: WidgetStateColor.resolveWith(
                          (states) => Colors.blueGrey.shade100,
                        ),
                        border: TableBorder.all(color: Colors.grey.shade200),
                        // *** NEW: Add sort indicators ***
                        sortColumnIndex: _sortColumnIndex,
                        sortAscending: _sortAscending,
                        columns: [
                          DataColumn(
                            label: Text('Name', style: _columnStyle()),
                            // *** NEW: Add onSort ***
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label:
                                Text('Position Title', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('Email', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('Phone', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('Benefit Tier', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('Hire Date', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('Emp #', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('UID', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('Last Activity', style: _columnStyle()),
                            onSort: _onSortColumn,
                          ),
                          DataColumn(
                            label: Text('Actions', style: _columnStyle()),
                            // No onSort for 'Actions' (not sortable)
                          ),
                        ],
                        rows: pageItems.map((user) {
                          return DataRow(
                            cells: [
                              DataCell(SelectableText(
                                  '${user.firstName} ${user.lastName}')),
                              DataCell(SelectableText(user.jobTitle)),
                              DataCell(SelectableText(user.email)),
                              DataCell(SelectableText(user.phone)),
                              DataCell(SelectableText(user.benefitTier ?? '')),
                              DataCell(SelectableText(
                                  formatStartDate(user.hireDate))),
                              DataCell(SelectableText(
                                  user.employeeNumber.toString())),
                              DataCell(SelectableText(user.id ?? 'N/A')),
                              DataCell(SelectableText(
                                  formatLastSignIn(user.lastActiveTime))),
                              DataCell(
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.blueGrey),
                                      onPressed: () {
                                        showDialog(
                                          context: context,
                                          builder: (context) =>
                                              EditEmployeeDialog(user: user),
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.red),
                                      onPressed: () =>
                                          deleteEmployee(context, user.email),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (totalPages > 1)
            Padding(
              padding: const EdgeInsets.only(top: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: _currentPage > 0 ? _goToPreviousPage : null,
                    child: const Text('Previous',
                        style: TextStyle(color: Colors.white)),
                  ),
                  const SizedBox(width: 20),
                  Text(
                    'Page ${_currentPage + 1} of $totalPages',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: Colors.blueGrey[800],
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(width: 20),
                  ElevatedButton(
                    onPressed:
                        _currentPage < totalPages - 1 ? _goToNextPage : null,
                    child: const Text('Next',
                        style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  TextStyle _columnStyle() => const TextStyle(fontWeight: FontWeight.bold);

  String formatLastSignIn(dynamic lastSignIn) {
    if (lastSignIn == null) {
      return 'No sign in yet';
    }
    DateTime date = _getDateTimeFromDynamic(lastSignIn);
    if (date == DateTime(0)) {
      return 'Invalid Date';
    }
    return '${date.month}/${date.day}/${date.year}';
  }

  String formatStartDate(String? hireDate) {
    if (hireDate == null || hireDate.isEmpty) {
      return 'N/A';
    }
    try {
      final parsedDate = DateTime.parse(hireDate);
      return '${parsedDate.month}/${parsedDate.day}/${parsedDate.year}';
    } catch (_) {
      return hireDate ?? 'Invalid Date';
    }
  }

  @override
  Widget build(BuildContext context) {
    final allUsersAsync = ref.watch(allUsersProvider);
    final jobTitlesAsync = ref.watch(jobTitlesProvider);

    return allUsersAsync.when(
      data: (freshUserList) {
        _cachedUserList ??= freshUserList;

        if (_phase == LoadPhase.initial) {
          _startFiltering(_cachedUserList!);
        }

        Widget listWidget;
        if (_phase == LoadPhase.initial || _phase == LoadPhase.computing) {
          listWidget = _buildShimmerList();
        } else {
          final pageItems = currentPageItems;
          listWidget = _buildEmployeeTable(pageItems);
        }

        return _buildCommonUI(listWidget, jobTitlesAsync);
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) =>
          Center(child: Text('Error loading employee data: $error')),
    );
  }
}
