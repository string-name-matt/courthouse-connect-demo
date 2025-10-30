import 'dart:convert';
import 'dart:html' as html;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../models/user_model.dart';
import '../../services/employee_report_analytics.dart';
import '../../services/employee_report_service.dart';

void showProfessionalReportDialog(
  BuildContext context,
  List<UserModel> allEmployees,
  List<UserModel> filteredEmployees,
) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => ProfessionalReportDialog(
      allEmployees: allEmployees,
      filteredEmployees: filteredEmployees,
    ),
  );
}

class ProfessionalReportDialog extends ConsumerStatefulWidget {
  final List<UserModel> allEmployees;
  final List<UserModel> filteredEmployees;

  const ProfessionalReportDialog({
    Key? key,
    required this.allEmployees,
    required this.filteredEmployees,
  }) : super(key: key);

  @override
  ConsumerState<ProfessionalReportDialog> createState() =>
      _ProfessionalReportDialogState();
}

class _ProfessionalReportDialogState
    extends ConsumerState<ProfessionalReportDialog>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<String> selectedFields = [];
  String reportName = '';
  bool includeFiltered = true;
  String selectedReportType = 'Standard Report';
  final TextEditingController _reportNameController = TextEditingController();

  // Advanced filters
  String? filterByJobTitle;
  String? filterByBenefitTier;
  bool? filterByActiveStatus;
  bool? filterByAdminStatus;
  bool? filterByInstructorStatus;
  bool? filterByFloaterStatus;

  // Report categories
  final Map<String, List<EmployeeReportField>> categorizedFields = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Initialize with default fields
    selectedFields = EmployeeReportService.getDefaultFields()
        .map((field) => field.key)
        .toList();

    // Set default report name
    final timestamp = DateFormat('MMM_dd_yyyy').format(DateTime.now());
    reportName = 'Employee_Report_$timestamp';
    _reportNameController.text = reportName;

    // Categorize fields
    _categorizeFields();
  }

  void _categorizeFields() {
    categorizedFields['Personal Info'] = EmployeeReportService.availableFields
        .where((f) => [
              'firstName',
              'lastName',
              'email',
              'primaryEmail',
              'phone',
              'dob',
              'profilePictureUrl'
            ].contains(f.key))
        .toList();

    categorizedFields['Employment'] = EmployeeReportService.availableFields
        .where((f) => [
              'jobTitle',
              'employeeNumber',
              'hireDate',
              'benefitTier',
              'isActive',
              'isFloater'
            ].contains(f.key))
        .toList();

    categorizedFields['Access & Permissions'] = EmployeeReportService
        .availableFields
        .where((f) => [
              'isAdmin',
              'managerForms',
              'isHrUser',
              'requiresPasswordChange'
            ].contains(f.key))
        .toList();

    categorizedFields['Contact Details'] = EmployeeReportService.availableFields
        .where((f) => ['elevatePhone', 'elevateExtension'].contains(f.key))
        .toList();

    categorizedFields['Teaching'] = EmployeeReportService.availableFields
        .where((f) => ['isInstructor', 'classesTaught'].contains(f.key))
        .toList();

    categorizedFields['System'] = EmployeeReportService.availableFields
        .where((f) => ['id', 'lastActiveTime', 'createdAt'].contains(f.key))
        .toList();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _reportNameController.dispose();
    super.dispose();
  }

  List<UserModel> get employeesToExport {
    // Start with base employees
    List<UserModel> employees =
        includeFiltered ? widget.filteredEmployees : widget.allEmployees;

    // Apply advanced filters
    if (filterByJobTitle != null) {
      employees =
          employees.where((e) => e.jobTitle == filterByJobTitle).toList();
    }

    if (filterByBenefitTier != null) {
      employees =
          employees.where((e) => e.benefitTier == filterByBenefitTier).toList();
    }

    if (filterByActiveStatus != null) {
      employees =
          employees.where((e) => e.isActive == filterByActiveStatus).toList();
    }

    if (filterByAdminStatus != null) {
      employees =
          employees.where((e) => e.isAdmin == filterByAdminStatus).toList();
    }

    if (filterByInstructorStatus != null) {
      employees = employees
          .where((e) => e.isInstructor == filterByInstructorStatus)
          .toList();
    }

    if (filterByFloaterStatus != null) {
      employees =
          employees.where((e) => e.isFloater == filterByFloaterStatus).toList();
    }

    return employees;
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final dialogWidth = screenSize.width * 0.9;
    final dialogHeight = screenSize.height * 0.85;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: dialogWidth > 1200 ? 1200 : dialogWidth,
        height: dialogHeight,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.blue[50]!, Colors.white],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildReportBuilderTab(),
                  _buildQuickReportsTab(),
                  _buildAnalyticsTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blueGrey[800]!, Colors.blueGrey[600]!],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.analytics, color: Colors.white, size: 32),
                  const SizedBox(width: 12),
                  Text(
                    'Employee Reporting System',
                    style: GoogleFonts.roboto(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TabBar(
            controller: _tabController,
            indicatorColor: Colors.white,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(
                icon: Icon(Icons.build),
                text: 'Custom Report',
              ),
              Tab(
                icon: Icon(Icons.flash_on),
                text: 'Quick Reports',
              ),
              Tab(
                icon: Icon(Icons.insights),
                text: 'Analytics',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportBuilderTab() {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildReportScopeSection(),
                const SizedBox(height: 24),
                _buildReportSettings(),
                const SizedBox(height: 24),
                _buildAdvancedFiltersSection(),
                const SizedBox(height: 24),
                _buildFieldSelectionByCategory(),
                const SizedBox(height: 24),
                _buildPreviewSection(),
                const SizedBox(height: 100), // Space for sticky buttons
              ],
            ),
          ),
        ),
        _buildStickyActionButtons(),
      ],
    );
  }

  Widget _buildReportScopeSection() {
    final baseFiltered =
        widget.filteredEmployees.length != widget.allEmployees.length;
    final totalExported = employeesToExport.length;
    final totalAvailable = includeFiltered
        ? widget.filteredEmployees.length
        : widget.allEmployees.length;
    final hasAdvancedFilters = filterByJobTitle != null ||
        filterByBenefitTier != null ||
        filterByActiveStatus != null ||
        filterByAdminStatus != null ||
        filterByInstructorStatus != null ||
        filterByFloaterStatus != null;

    final isFiltered = baseFiltered || hasAdvancedFilters;

    return Card(
      elevation: 4,
      color:
          isFiltered && includeFiltered ? Colors.orange[50] : Colors.purple[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isFiltered && includeFiltered
                          ? Icons.filter_alt
                          : Icons.people,
                      color: isFiltered && includeFiltered
                          ? Colors.orange[700]
                          : Colors.purple[700],
                      size: 28,
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Report Scope',
                          style: GoogleFonts.roboto(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isFiltered && includeFiltered
                                ? Colors.orange[900]
                                : Colors.purple[900],
                          ),
                        ),
                        Text(
                          '$totalExported ${totalExported == 1 ? 'employee' : 'employees'} will be included',
                          style: GoogleFonts.roboto(
                            fontSize: 13,
                            color: Colors.blueGrey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _showEmployeeListPreview,
                  icon: const Icon(Icons.visibility, size: 18),
                  label: const Text('View Employee List'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isFiltered && includeFiltered
                        ? Colors.orange[600]
                        : Colors.purple[600],
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Warning for filtered data
            if (isFiltered && includeFiltered) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[300]!, width: 2),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber,
                        color: Colors.orange[800], size: 28),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Filters Active: ${widget.allEmployees.length - totalExported} employees excluded',
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.orange[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            baseFiltered
                                ? 'Using page filters${hasAdvancedFilters ? ' + advanced filters' : ''}'
                                : 'Using advanced filters only',
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.orange[800],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.purple[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.purple[800], size: 28),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Full Report: All ${widget.allEmployees.length} employees',
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.purple[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Every employee in the system will be included',
                            style: GoogleFonts.roboto(
                              fontSize: 13,
                              color: Colors.purple[800],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReportSettings() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.settings, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Text(
                  'Report Configuration',
                  style: GoogleFonts.roboto(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey[800],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            TextField(
              controller: _reportNameController,
              decoration: InputDecoration(
                labelText: 'Report Name',
                labelStyle: GoogleFonts.roboto(),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.edit),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              onChanged: (value) {
                setState(() {
                  reportName = value;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdvancedFiltersSection() {
    // Get unique job titles and benefit tiers from all employees
    final uniqueJobTitles = widget.allEmployees
        .where((e) => e.jobTitle != null && e.jobTitle!.isNotEmpty)
        .map((e) => e.jobTitle!)
        .toSet()
        .toList()
      ..sort();

    final uniqueBenefitTiers = widget.allEmployees
        .where((e) => e.benefitTier != null && e.benefitTier!.isNotEmpty)
        .map((e) => e.benefitTier!)
        .toSet()
        .toList()
      ..sort();

    // Count active filters
    int activeFilterCount = 0;
    if (filterByJobTitle != null) activeFilterCount++;
    if (filterByBenefitTier != null) activeFilterCount++;
    if (filterByActiveStatus != null) activeFilterCount++;
    if (filterByAdminStatus != null) activeFilterCount++;
    if (filterByInstructorStatus != null) activeFilterCount++;
    if (filterByFloaterStatus != null) activeFilterCount++;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.filter_list, color: Colors.blueGrey),
                    const SizedBox(width: 8),
                    Text(
                      'Advanced Filters',
                      style: GoogleFonts.roboto(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                    if (activeFilterCount > 0) ...[
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange[100],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.orange[300]!),
                        ),
                        child: Text(
                          '$activeFilterCount active',
                          style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w600,
                            color: Colors.orange[900],
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (activeFilterCount > 0)
                  TextButton.icon(
                    onPressed: () {
                      setState(() {
                        filterByJobTitle = null;
                        filterByBenefitTier = null;
                        filterByActiveStatus = null;
                        filterByAdminStatus = null;
                        filterByInstructorStatus = null;
                        filterByFloaterStatus = null;
                      });
                    },
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Clear All Filters'),
                  ),
              ],
            ),
            const Divider(height: 24),

            // Quick filter presets
            Text(
              'Quick Filters',
              style: GoogleFonts.roboto(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey[700],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('All Admins'),
                  selected: filterByAdminStatus == true,
                  onSelected: (selected) {
                    setState(() {
                      filterByAdminStatus = selected ? true : null;
                    });
                  },
                  selectedColor: Colors.orange[200],
                  checkmarkColor: Colors.orange[900],
                ),
                FilterChip(
                  label: const Text('All Instructors'),
                  selected: filterByInstructorStatus == true,
                  onSelected: (selected) {
                    setState(() {
                      filterByInstructorStatus = selected ? true : null;
                    });
                  },
                  selectedColor: Colors.orange[200],
                  checkmarkColor: Colors.orange[900],
                ),
                FilterChip(
                  label: const Text('Club Directors'),
                  selected: filterByJobTitle == 'Club Director',
                  onSelected: (selected) {
                    setState(() {
                      filterByJobTitle = selected ? 'Club Director' : null;
                    });
                  },
                  selectedColor: Colors.orange[200],
                  checkmarkColor: Colors.orange[900],
                ),
                FilterChip(
                  label: const Text('Active Only'),
                  selected: filterByActiveStatus == true,
                  onSelected: (selected) {
                    setState(() {
                      filterByActiveStatus = selected ? true : null;
                    });
                  },
                  selectedColor: Colors.orange[200],
                  checkmarkColor: Colors.orange[900],
                ),
                FilterChip(
                  label: const Text('Floaters'),
                  selected: filterByFloaterStatus == true,
                  onSelected: (selected) {
                    setState(() {
                      filterByFloaterStatus = selected ? true : null;
                    });
                  },
                  selectedColor: Colors.orange[200],
                  checkmarkColor: Colors.orange[900],
                ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 20),

            // Detailed filters
            Text(
              'Detailed Filters',
              style: GoogleFonts.roboto(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.blueGrey[700],
              ),
            ),
            const SizedBox(height: 16),

            // Job Title and Benefit Tier dropdowns
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: filterByJobTitle,
                    decoration: InputDecoration(
                      labelText: 'Filter by Job Title',
                      labelStyle: GoogleFonts.roboto(),
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[50],
                      prefixIcon: const Icon(Icons.work),
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: null,
                        child: Text(
                          'All Job Titles',
                          style: GoogleFonts.roboto(color: Colors.grey[600]),
                        ),
                      ),
                      ...uniqueJobTitles.map((title) => DropdownMenuItem(
                            value: title,
                            child: Text(title, style: GoogleFonts.roboto()),
                          )),
                    ],
                    onChanged: (value) {
                      setState(() {
                        filterByJobTitle = value;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: filterByBenefitTier,
                    decoration: InputDecoration(
                      labelText: 'Filter by Benefit Tier',
                      labelStyle: GoogleFonts.roboto(),
                      border: const OutlineInputBorder(),
                      filled: true,
                      fillColor: Colors.grey[50],
                      prefixIcon: const Icon(Icons.card_membership),
                    ),
                    items: [
                      DropdownMenuItem<String>(
                        value: null,
                        child: Text(
                          'All Benefit Tiers',
                          style: GoogleFonts.roboto(color: Colors.grey[600]),
                        ),
                      ),
                      ...uniqueBenefitTiers.map((tier) => DropdownMenuItem(
                            value: tier,
                            child: Text(tier, style: GoogleFonts.roboto()),
                          )),
                    ],
                    onChanged: (value) {
                      setState(() {
                        filterByBenefitTier = value;
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Tri-state checkboxes
            Wrap(
              spacing: 24,
              runSpacing: 12,
              children: [
                _buildTriStateCheckbox(
                  label: 'Active Status',
                  value: filterByActiveStatus,
                  onChanged: (value) {
                    setState(() {
                      filterByActiveStatus = value;
                    });
                  },
                  trueLabel: 'Active',
                  falseLabel: 'Inactive',
                ),
                _buildTriStateCheckbox(
                  label: 'Admin Status',
                  value: filterByAdminStatus,
                  onChanged: (value) {
                    setState(() {
                      filterByAdminStatus = value;
                    });
                  },
                  trueLabel: 'Admin',
                  falseLabel: 'Non-Admin',
                ),
                _buildTriStateCheckbox(
                  label: 'Instructor Status',
                  value: filterByInstructorStatus,
                  onChanged: (value) {
                    setState(() {
                      filterByInstructorStatus = value;
                    });
                  },
                  trueLabel: 'Instructor',
                  falseLabel: 'Non-Instructor',
                ),
                _buildTriStateCheckbox(
                  label: 'Floater Status',
                  value: filterByFloaterStatus,
                  onChanged: (value) {
                    setState(() {
                      filterByFloaterStatus = value;
                    });
                  },
                  trueLabel: 'Floater',
                  falseLabel: 'Non-Floater',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTriStateCheckbox({
    required String label,
    required bool? value,
    required Function(bool?) onChanged,
    required String trueLabel,
    required String falseLabel,
  }) {
    // Determine state for better UI clarity
    final stateIcon = value == null
        ? Icons.radio_button_unchecked
        : value == true
            ? Icons.check_circle
            : Icons.cancel;

    final stateColor = value == null
        ? Colors.grey[600]!
        : value == true
            ? Colors.green[700]!
            : Colors.red[700]!;

    return InkWell(
      onTap: () {
        // Cycle through: null -> true -> false -> null
        if (value == null) {
          onChanged(true);
        } else if (value == true) {
          onChanged(false);
        } else {
          onChanged(null);
        }
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: value == null ? Colors.grey[50] : Colors.orange[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: value == null ? Colors.grey[300]! : Colors.orange[400]!,
            width: 2,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(stateIcon, color: stateColor, size: 28),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: GoogleFonts.roboto(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: Colors.blueGrey[800],
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: stateColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: stateColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    value == null
                        ? 'Showing All'
                        : value == true
                            ? '✓ Only $trueLabel'
                            : '✗ Only $falseLabel',
                    style: GoogleFonts.roboto(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: stateColor,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Click to cycle through options',
                  style: GoogleFonts.roboto(
                    fontSize: 10,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldSelectionByCategory() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.checklist, color: Colors.blueGrey),
                    const SizedBox(width: 8),
                    Text(
                      'Select Fields',
                      style: GoogleFonts.roboto(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Chip(
                      label: Text(
                        '${selectedFields.length} of ${EmployeeReportService.availableFields.length} selected',
                        style: GoogleFonts.roboto(fontWeight: FontWeight.w600),
                      ),
                      backgroundColor: Colors.green[100],
                      avatar: const Icon(Icons.check_circle, size: 18),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          if (selectedFields.length ==
                              EmployeeReportService.availableFields.length) {
                            selectedFields.clear();
                          } else {
                            selectedFields = EmployeeReportService
                                .availableFields
                                .map((f) => f.key)
                                .toList();
                          }
                        });
                      },
                      icon: Icon(
                        selectedFields.length ==
                                EmployeeReportService.availableFields.length
                            ? Icons.deselect
                            : Icons.select_all,
                      ),
                      label: Text(
                        selectedFields.length ==
                                EmployeeReportService.availableFields.length
                            ? 'Deselect All'
                            : 'Select All',
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        setState(() {
                          selectedFields =
                              EmployeeReportService.getDefaultFields()
                                  .map((f) => f.key)
                                  .toList();
                        });
                      },
                      icon: const Icon(Icons.restore),
                      label: const Text('Reset to Default'),
                    ),
                  ],
                ),
              ],
            ),
            const Divider(height: 24),
            ...categorizedFields.entries.map((entry) {
              return _buildCategorySection(entry.key, entry.value);
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySection(
      String categoryName, List<EmployeeReportField> fields) {
    if (fields.isEmpty) return const SizedBox.shrink();

    final allSelected = fields.every((f) => selectedFields.contains(f.key));
    final someSelected = fields.any((f) => selectedFields.contains(f.key));

    return ExpansionTile(
      initiallyExpanded:
          categoryName == 'Personal Info' || categoryName == 'Employment',
      leading: Checkbox(
        value: allSelected,
        tristate: true,
        onChanged: (value) {
          setState(() {
            if (allSelected || someSelected) {
              // Deselect all in this category
              for (var field in fields) {
                selectedFields.remove(field.key);
              }
            } else {
              // Select all in this category
              for (var field in fields) {
                if (!selectedFields.contains(field.key)) {
                  selectedFields.add(field.key);
                }
              }
            }
          });
        },
      ),
      title: Text(
        categoryName,
        style: GoogleFonts.roboto(
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      subtitle: Text(
        '${fields.where((f) => selectedFields.contains(f.key)).length}/${fields.length} selected',
        style: GoogleFonts.roboto(fontSize: 12),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: fields.map((field) {
              final isSelected = selectedFields.contains(field.key);
              return FilterChip(
                selected: isSelected,
                label: Text(field.displayName),
                avatar:
                    field.isDefault ? const Icon(Icons.star, size: 16) : null,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      selectedFields.add(field.key);
                    } else {
                      selectedFields.remove(field.key);
                    }
                  });
                },
                selectedColor: Colors.blue[200],
                checkmarkColor: Colors.blue[900],
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _buildPreviewSection() {
    final summary = EmployeeReportService.getReportSummary(employeesToExport);

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.preview, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Text(
                  'Report Preview',
                  style: GoogleFonts.roboto(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey[800],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                _buildMetricCard(
                  'Total Employees',
                  summary['totalEmployees'].toString(),
                  Icons.people,
                  Colors.blue,
                ),
                _buildMetricCard(
                  'Active',
                  summary['activeEmployees'].toString(),
                  Icons.check_circle,
                  Colors.green,
                ),
                _buildMetricCard(
                  'Inactive',
                  summary['inactiveEmployees'].toString(),
                  Icons.cancel,
                  Colors.red,
                ),
                _buildMetricCard(
                  'Admins',
                  summary['adminCount'].toString(),
                  Icons.admin_panel_settings,
                  Colors.purple,
                ),
                _buildMetricCard(
                  'Instructors',
                  summary['instructorCount'].toString(),
                  Icons.school,
                  Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.roboto(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.roboto(
                  fontSize: 12,
                  color: Colors.blueGrey[600],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final canGenerate = selectedFields.isNotEmpty && reportName.isNotEmpty;

    return Card(
      elevation: 4,
      color: Colors.blueGrey[50],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.download, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Text(
                  'Generate Report',
                  style: GoogleFonts.roboto(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueGrey[800],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            if (!canGenerate)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[300]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning, color: Colors.orange),
                    const SizedBox(width: 12),
                    Text(
                      'Please select at least one field and enter a report name',
                      style: GoogleFonts.roboto(color: Colors.orange[900]),
                    ),
                  ],
                ),
              ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ElevatedButton.icon(
                  onPressed: canGenerate ? _generateCSVReport : null,
                  icon: const Icon(Icons.table_chart),
                  label: const Text('Download CSV'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: canGenerate ? _generateGoogleSheetsReport : null,
                  icon: const Icon(Icons.web),
                  label: const Text('Google Sheets Format'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _generateExecutiveSummary,
                  icon: const Icon(Icons.summarize),
                  label: const Text('Executive Summary'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    backgroundColor: Colors.purple,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: canGenerate ? _showReportPreview : null,
                  icon: const Icon(Icons.visibility),
                  label: const Text('Preview Report'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickReportsTab() {
    final quickReports = EmployeeReportAnalytics.getQuickReportPresets();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Report Templates',
            style: GoogleFonts.roboto(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pre-configured reports for common use cases',
            style: GoogleFonts.roboto(
              fontSize: 14,
              color: Colors.blueGrey[600],
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.5,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: quickReports.length,
              itemBuilder: (context, index) {
                final report = quickReports[index];
                return _buildQuickReportCard(report);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickReportCard(Map<String, dynamic> report) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            selectedFields = List<String>.from(report['fields']);
            reportName =
                '${report['name']}_${DateFormat('MMM_dd').format(DateTime.now())}';
            _reportNameController.text = reportName;
            _tabController.animateTo(0); // Switch to custom report tab
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Template "${report['name']}" applied'),
              backgroundColor: Colors.green,
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  report['icon'] as IconData,
                  size: 32,
                  color: Colors.blue[800],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      report['name'],
                      style: GoogleFonts.roboto(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report['description'],
                      style: GoogleFonts.roboto(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.download),
                onPressed: () {
                  EmployeeReportService.generateCSVReport(
                    employees: employeesToExport,
                    selectedFields: List<String>.from(report['fields']),
                    reportName: report['name'],
                    context: context,
                  );
                },
                tooltip: 'Download Now',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    final analytics =
        EmployeeReportAnalytics.getAdvancedAnalytics(employeesToExport);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Employee Analytics Dashboard',
            style: GoogleFonts.roboto(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Comprehensive insights into your workforce',
            style: GoogleFonts.roboto(
              fontSize: 14,
              color: Colors.blueGrey[600],
            ),
          ),
          const SizedBox(height: 24),
          _buildAnalyticsSection('Key Metrics', analytics['keyMetrics']),
          const SizedBox(height: 16),
          _buildAnalyticsSection(
              'Department Analysis', analytics['departmentAnalysis']),
          const SizedBox(height: 16),
          _buildAnalyticsSection(
              'Activity Analysis', analytics['activityAnalysis']),
          const SizedBox(height: 16),
          _buildAnalyticsSection(
              'Tenure Analysis', analytics['tenureAnalysis']),
        ],
      ),
    );
  }

  Widget _buildAnalyticsSection(String title, dynamic data) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.roboto(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey[800],
              ),
            ),
            const Divider(height: 24),
            if (data is Map) ...[
              ...data.entries.map((entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          entry.key,
                          style: GoogleFonts.roboto(fontSize: 14),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            entry.value.toString(),
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[900],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }

  void _generateCSVReport() {
    EmployeeReportService.generateCSVReport(
      employees: employeesToExport,
      selectedFields: selectedFields,
      reportName: reportName,
      context: context,
    );
  }

  void _generateGoogleSheetsReport() {
    EmployeeReportService.generateGoogleSheetsReport(
      employees: employeesToExport,
      selectedFields: selectedFields,
      reportName: reportName,
      context: context,
    );
  }

  void _generateExecutiveSummary() {
    final summary =
        EmployeeReportAnalytics.generateExecutiveSummary(employeesToExport);

    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final filename = 'Executive_Summary_$timestamp.txt';

    if (kIsWeb) {
      final bytes = utf8.encode(summary);
      final blob = html.Blob([bytes], 'text/plain');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.document.createElement('a') as html.AnchorElement
        ..href = url
        ..style.display = 'none'
        ..download = filename;
      html.document.body?.children.add(anchor);
      anchor.click();
      html.document.body?.children.remove(anchor);
      html.Url.revokeObjectUrl(url);
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Executive summary "$filename" downloaded!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Widget _buildStickyActionButtons() {
    final canGenerate = selectedFields.isNotEmpty && reportName.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!canGenerate)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.orange[300]!),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning, color: Colors.orange[800], size: 20),
                  const SizedBox(width: 12),
                  Text(
                    'Select at least one field and enter a report name',
                    style: GoogleFonts.roboto(
                      fontSize: 13,
                      color: Colors.orange[900],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: canGenerate ? _generateCSVReport : null,
                icon: const Icon(Icons.table_chart, size: 20),
                label: const Text('CSV'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: canGenerate ? _generateGoogleSheetsReport : null,
                icon: const Icon(Icons.web, size: 20),
                label: const Text('Sheets'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
              ElevatedButton.icon(
                onPressed: _generateExecutiveSummary,
                icon: const Icon(Icons.summarize, size: 20),
                label: const Text('Summary'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  backgroundColor: Colors.purple,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
              OutlinedButton.icon(
                onPressed: canGenerate ? _showReportPreview : null,
                icon: const Icon(Icons.visibility, size: 20),
                label: const Text('Preview'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showEmployeeListPreview() {
    final baseFiltered =
        widget.filteredEmployees.length != widget.allEmployees.length;
    final totalExported = employeesToExport.length;
    final excludedEmployees = widget.allEmployees
        .where((emp) => !employeesToExport.contains(emp))
        .toList();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 800,
          constraints: const BoxConstraints(maxHeight: 700),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.blueGrey[700]!, Colors.blueGrey[500]!],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          baseFiltered ? Icons.filter_alt : Icons.people,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Employee List',
                              style: GoogleFonts.roboto(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              '$totalExported ${totalExported == 1 ? 'employee' : 'employees'} in report',
                              style: GoogleFonts.roboto(
                                fontSize: 13,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 28),
                    ),
                  ],
                ),
              ),

              // Tab bar if there are excluded employees
              if (excludedEmployees.isNotEmpty)
                DefaultTabController(
                  length: 2,
                  child: Column(
                    children: [
                      TabBar(
                        labelColor: Colors.green[700],
                        unselectedLabelColor: Colors.grey[600],
                        indicatorColor: Colors.green[700],
                        tabs: [
                          Tab(
                            icon: const Icon(Icons.check_circle_outline),
                            text: 'Included (${employeesToExport.length})',
                          ),
                          Tab(
                            icon: const Icon(Icons.cancel_outlined),
                            text: 'Excluded (${excludedEmployees.length})',
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 550,
                        child: TabBarView(
                          children: [
                            _buildEmployeeListView(
                                employeesToExport, Colors.green, true),
                            _buildEmployeeListView(
                                excludedEmployees, Colors.red, false),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                Expanded(
                  child: _buildEmployeeListView(
                      employeesToExport, Colors.purple, true),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmployeeListView(
      List<UserModel> employees, Color themeColor, bool isIncluded) {
    if (employees.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No employees',
              style: GoogleFonts.roboto(fontSize: 18, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    final sortedEmployees = List<UserModel>.from(employees)
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: themeColor.withOpacity(0.1),
          child: Row(
            children: [
              Icon(isIncluded ? Icons.check_circle : Icons.cancel,
                  color: themeColor, size: 24),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isIncluded
                      ? 'These employees will be included in the report'
                      : 'These employees will NOT be included',
                  style: GoogleFonts.roboto(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sortedEmployees.length,
            itemBuilder: (context, index) {
              final employee = sortedEmployees[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    backgroundColor: themeColor.withOpacity(0.2),
                    child: Text(
                      employee.firstName.isNotEmpty
                          ? employee.firstName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    employee.fullName,
                    style: GoogleFonts.roboto(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${employee.jobTitle}${employee.club != null && employee.club!.isNotEmpty ? ' • ${employee.club}' : ''}',
                    style: GoogleFonts.roboto(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!employee.isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: Colors.red[100],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'INACTIVE',
                            style: GoogleFonts.roboto(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.red[900],
                            ),
                          ),
                        ),
                      Text(
                        '#${employee.employeeNumber}',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey[600],
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  void _showReportPreview() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 1000,
          constraints: const BoxConstraints(maxHeight: 700),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Report Preview: $reportName',
                    style: GoogleFonts.roboto(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Text(
                    '${employeesToExport.length} employees • ${selectedFields.length} fields',
                    style: GoogleFonts.roboto(fontSize: 14),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.blue[200]!),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.swap_horiz,
                            size: 14, color: Colors.blue[700]),
                        const SizedBox(width: 4),
                        Text(
                          'Scroll or drag to see all fields',
                          style: GoogleFonts.roboto(
                            fontSize: 11,
                            color: Colors.blue[900],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return ScrollConfiguration(
                      behavior: ScrollConfiguration.of(context).copyWith(
                        dragDevices: {
                          PointerDeviceKind.touch,
                          PointerDeviceKind.mouse,
                        },
                      ),
                      child: Scrollbar(
                        thumbVisibility: true,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columnSpacing: 20,
                              headingRowColor: MaterialStateProperty.all(
                                  Colors.blueGrey[50]),
                              columns: selectedFields.map((fieldKey) {
                                final field = EmployeeReportService
                                    .availableFields
                                    .firstWhere((f) => f.key == fieldKey);
                                return DataColumn(
                                  label: Text(
                                    field.displayName,
                                    style: GoogleFonts.roboto(
                                        fontWeight: FontWeight.bold),
                                  ),
                                );
                              }).toList(),
                              rows: employeesToExport.take(10).map((employee) {
                                return DataRow(
                                  cells: selectedFields.map((fieldKey) {
                                    final value =
                                        EmployeeReportService.formatFieldValue(
                                            employee, fieldKey);
                                    return DataCell(
                                      Text(
                                        value,
                                        style: GoogleFonts.roboto(fontSize: 13),
                                      ),
                                    );
                                  }).toList(),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.grey[700]),
                    const SizedBox(width: 8),
                    if (employeesToExport.length > 10)
                      Text(
                        'Showing first 10 of ${employeesToExport.length} employees',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey[700],
                        ),
                      )
                    else
                      Text(
                        'Showing all ${employeesToExport.length} employees',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey[700],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
