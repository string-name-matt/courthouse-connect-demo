import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../models/user_model.dart';
import '../../services/employee_report_analytics.dart';
import '../../services/employee_report_service.dart';

class EmployeeReportBuilder extends ConsumerStatefulWidget {
  final List<UserModel> employees;
  final List<UserModel> filteredEmployees;

  const EmployeeReportBuilder({
    Key? key,
    required this.employees,
    required this.filteredEmployees,
  }) : super(key: key);

  @override
  ConsumerState<EmployeeReportBuilder> createState() =>
      _EmployeeReportBuilderState();
}

class _EmployeeReportBuilderState extends ConsumerState<EmployeeReportBuilder> {
  List<String> selectedFields = [];
  String reportName = '';
  bool includeFiltered = true;
  bool showAdvanced = false;
  final TextEditingController _reportNameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Start with default fields selected
    selectedFields = EmployeeReportService.getDefaultFields()
        .map((field) => field.key)
        .toList();

    // Set default report name
    final timestamp = DateFormat('MMM_dd_yyyy').format(DateTime.now());
    reportName = 'Employee_Report_$timestamp';
    _reportNameController.text = reportName;
  }

  @override
  void dispose() {
    _reportNameController.dispose();
    super.dispose();
  }

  List<UserModel> get employeesToExport {
    return includeFiltered ? widget.filteredEmployees : widget.employees;
  }

  @override
  Widget build(BuildContext context) {
    final isFiltered =
        widget.filteredEmployees.length != widget.employees.length;

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const Icon(Icons.assessment, color: Colors.blueGrey),
        title: const Text(
          'Employee Report Builder',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          isFiltered && includeFiltered
              ? 'Filtered report: ${employeesToExport.length} of ${widget.employees.length} employees'
              : 'Full report: ${employeesToExport.length} employees',
          style: TextStyle(
            color: isFiltered && includeFiltered
                ? Colors.orange[700]
                : Colors.grey[600],
            fontWeight: isFiltered && includeFiltered
                ? FontWeight.w600
                : FontWeight.normal,
          ),
        ),
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              // Calculate responsive height based on screen size
              final screenHeight = MediaQuery.of(context).size.height;
              final maxHeight = screenHeight < 800
                  ? screenHeight * 0.7 // 70% of screen on small screens
                  : screenHeight < 1000
                      ? screenHeight * 0.75 // 75% on medium screens
                      : 700.0; // Fixed 700px on large screens

              return Container(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildReportScope(),
                            const SizedBox(height: 16),
                            _buildReportSettings(),
                            const SizedBox(height: 16),
                            _buildFieldSelection(),
                            const SizedBox(height: 16),
                            _buildReportSummary(),
                            const SizedBox(height: 80),
                            // Space for sticky buttons
                          ],
                        ),
                      ),
                    ),
                    _buildStickyActionButtons(),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReportScope() {
    final isFiltered =
        widget.filteredEmployees.length != widget.employees.length;
    final excludedCount =
        widget.employees.length - widget.filteredEmployees.length;

    return Card(
      color:
          includeFiltered && isFiltered ? Colors.orange[50] : Colors.purple[50],
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  includeFiltered && isFiltered
                      ? Icons.filter_alt
                      : Icons.people,
                  color: includeFiltered && isFiltered
                      ? Colors.orange[700]
                      : Colors.purple[700],
                ),
                const SizedBox(width: 8),
                Text(
                  'Report Scope',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: includeFiltered && isFiltered
                        ? Colors.orange[900]
                        : Colors.purple[900],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Scope selector
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: includeFiltered && isFiltered
                      ? Colors.orange[300]!
                      : Colors.purple[300]!,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Radio<bool>(
                              value: false,
                              groupValue: includeFiltered,
                              onChanged: (value) {
                                setState(() {
                                  includeFiltered = value!;
                                });
                              },
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'All Employees',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15),
                                  ),
                                  Text(
                                    'Export all ${widget.employees.length} employees in the system',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20),
                        Row(
                          children: [
                            Radio<bool>(
                              value: true,
                              groupValue: includeFiltered,
                              onChanged: (value) {
                                setState(() {
                                  includeFiltered = value!;
                                });
                              },
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Text(
                                        'Filtered Employees',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15),
                                      ),
                                      if (isFiltered) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: Colors.orange[600],
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: const Text(
                                            'ACTIVE',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    'Export ${widget.filteredEmployees.length} employees matching current filters',
                                    style: TextStyle(
                                        fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Warning when filters are active
            if (isFiltered && includeFiltered) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[100],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[300]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.orange[800]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Filters Active: $excludedCount ${excludedCount == 1 ? 'employee' : 'employees'} excluded',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Only filtered employees will be included in the report.',
                            style: TextStyle(
                                fontSize: 12, color: Colors.orange[800]),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showEmployeePreview(),
                      child: const Text('View List'),
                    ),
                  ],
                ),
              ),
            ],

            // Info when showing all employees
            if (!includeFiltered || !isFiltered) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.purple[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.purple[800]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Full Report: All ${widget.employees.length} employees',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.purple[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Every employee in the system will be included.',
                            style: TextStyle(
                                fontSize: 12, color: Colors.purple[800]),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () => _showEmployeePreview(),
                      child: const Text('View List'),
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
      color: Colors.blue[50],
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Report Settings',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reportNameController,
              decoration: const InputDecoration(
                labelText: 'Report Name',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.edit),
                filled: true,
                fillColor: Colors.white,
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

  Widget _buildFieldSelection() {
    return Card(
      color: Colors.green[50],
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Select Fields to Include',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        setState(() {
                          selectedFields =
                              EmployeeReportService.getDefaultFields()
                                  .map((field) => field.key)
                                  .toList();
                        });
                      },
                      child: const Text('Reset to Default'),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () {
                        setState(() {
                          if (selectedFields.length ==
                              EmployeeReportService.availableFields.length) {
                            selectedFields.clear();
                          } else {
                            selectedFields = EmployeeReportService
                                .availableFields
                                .map((field) => field.key)
                                .toList();
                          }
                        });
                      },
                      child: Text(
                        selectedFields.length ==
                                EmployeeReportService.availableFields.length
                            ? 'Deselect All'
                            : 'Select All',
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${selectedFields.length} of ${EmployeeReportService.availableFields.length} fields selected',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            _buildFieldGrid(),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth < 600
            ? 1
            : constraints.maxWidth < 900
                ? 2
                : 3;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            childAspectRatio: 4,
            crossAxisSpacing: 8,
            mainAxisSpacing: 4,
          ),
          itemCount: EmployeeReportService.availableFields.length,
          itemBuilder: (context, index) {
            final field = EmployeeReportService.availableFields[index];
            final isSelected = selectedFields.contains(field.key);

            return CheckboxListTile(
              dense: true,
              title: Text(
                field.displayName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      field.isDefault ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              subtitle: Text(
                field.description,
                style: const TextStyle(fontSize: 11),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              value: isSelected,
              onChanged: (bool? value) {
                setState(() {
                  if (value == true) {
                    selectedFields.add(field.key);
                  } else {
                    selectedFields.remove(field.key);
                  }
                });
              },
              secondary: field.isDefault
                  ? const Icon(Icons.star, size: 16, color: Colors.amber)
                  : null,
            );
          },
        );
      },
    );
  }

  Widget _buildReportSummary() {
    final summary = EmployeeReportService.getReportSummary(employeesToExport);

    return Card(
      color: Colors.orange[50],
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Report Preview',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _buildSummaryChip('Total Employees',
                    summary['totalEmployees'].toString(), Icons.people),
                _buildSummaryChip(
                    'Active',
                    summary['activeEmployees'].toString(),
                    Icons.check_circle,
                    Colors.green),
                _buildSummaryChip(
                    'Inactive',
                    summary['inactiveEmployees'].toString(),
                    Icons.cancel,
                    Colors.red),
                _buildSummaryChip('Admins', summary['adminCount'].toString(),
                    Icons.admin_panel_settings, Colors.purple),
                _buildSummaryChip(
                    'Instructors',
                    summary['instructorCount'].toString(),
                    Icons.school,
                    Colors.blue),
              ],
            ),
            const SizedBox(height: 8),
            ExpansionTile(
              title: const Text('Department Breakdown',
                  style: TextStyle(fontSize: 14)),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: (summary['departmentCounts'] as Map<String, int>)
                      .entries
                      .map((entry) => Chip(
                            label: Text('${entry.key}: ${entry.value}'),
                            backgroundColor: Colors.blue[100],
                          ))
                      .toList(),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryChip(String label, String value, IconData icon,
      [Color? color]) {
    return Chip(
      avatar: Icon(icon, size: 16, color: color ?? Colors.grey[600]),
      label: Text('$label: $value'),
      backgroundColor: Colors.white,
    );
  }

  Widget _buildStickyActionButtons() {
    final canGenerate = selectedFields.isNotEmpty && reportName.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!canGenerate)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.orange[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.warning, color: Colors.orange, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Please select at least one field and enter a report name',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              ElevatedButton.icon(
                onPressed: canGenerate ? () => _generateCSVReport() : null,
                icon: const Icon(Icons.table_chart, size: 18),
                label: const Text('CSV'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
              ElevatedButton.icon(
                onPressed:
                    canGenerate ? () => _generateGoogleSheetsReport() : null,
                icon: const Icon(Icons.web, size: 18),
                label: const Text('Sheets'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _generateExecutiveSummary(),
                icon: const Icon(Icons.summarize, size: 18),
                label: const Text('Summary'),
                style: ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  backgroundColor: Colors.purple,
                  foregroundColor: Colors.white,
                ),
              ),
              OutlinedButton.icon(
                onPressed: canGenerate ? () => _showReportPreview() : null,
                icon: const Icon(Icons.preview, size: 18),
                label: const Text('Preview'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showQuickReports(),
                icon: const Icon(Icons.flash_on, size: 18),
                label: const Text('Quick'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _showAnalytics(),
                icon: const Icon(Icons.analytics, size: 18),
                label: const Text('Analytics'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ],
          ),
        ],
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

    // Generate filename with timestamp
    final timestamp = DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
    final filename = 'Executive_Summary_$timestamp.txt';

    // Download the summary as a text file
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
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showQuickReports() {
    final quickReports = EmployeeReportAnalytics.getQuickReportPresets();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 600,
          constraints: const BoxConstraints(maxHeight: 700),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Quick Report Templates',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: quickReports.length,
                  itemBuilder: (context, index) {
                    final report = quickReports[index];
                    return Card(
                      child: ListTile(
                        leading: Icon(
                          report['icon'] as IconData,
                          color: Colors.blueGrey,
                          size: 32,
                        ),
                        title: Text(
                          report['name'],
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(report['description']),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.visibility),
                              onPressed: () {
                                setState(() {
                                  selectedFields =
                                      List<String>.from(report['fields']);
                                  reportName =
                                      '${report['name']}_${DateFormat('MMM_dd').format(DateTime.now())}';
                                  _reportNameController.text = reportName;
                                });
                                Navigator.of(context).pop();
                              },
                              tooltip: 'Use Template',
                            ),
                            IconButton(
                              icon: const Icon(Icons.download),
                              onPressed: () {
                                Navigator.of(context).pop();
                                EmployeeReportService.generateCSVReport(
                                  employees: employeesToExport,
                                  selectedFields:
                                      List<String>.from(report['fields']),
                                  reportName: report['name'],
                                  context: context,
                                );
                              },
                              tooltip: 'Download Now',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAnalytics() {
    final analytics =
        EmployeeReportAnalytics.getAdvancedAnalytics(employeesToExport);

    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 800,
          constraints: const BoxConstraints(maxHeight: 700),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Employee Analytics Dashboard',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildAnalyticsSection(
                          'Key Metrics', analytics['keyMetrics']),
                      const SizedBox(height: 16),
                      _buildAnalyticsSection('Department Analysis',
                          analytics['departmentAnalysis']),
                      const SizedBox(height: 16),
                      _buildAnalyticsSection(
                          'Activity Analysis', analytics['activityAnalysis']),
                      const SizedBox(height: 16),
                      _buildAnalyticsSection(
                          'Tenure Analysis', analytics['tenureAnalysis']),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyticsSection(String title, dynamic data) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (data is Map<String, dynamic>) ...[
              ...data.entries.map((entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key),
                        Text(
                          entry.value.toString(),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  )),
            ] else if (data is Map<String, int>) ...[
              ...data.entries.map((entry) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key),
                        Text(
                          entry.value.toString(),
                          style: const TextStyle(fontWeight: FontWeight.w600),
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
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                  '${employeesToExport.length} employees • ${selectedFields.length} fields'),
              const SizedBox(height: 16),
              Expanded(
                child: Scrollbar(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columnSpacing: 20,
                      columns: selectedFields.map((fieldKey) {
                        final field = EmployeeReportService.availableFields
                            .firstWhere((f) => f.key == fieldKey);
                        return DataColumn(label: Text(field.displayName));
                      }).toList(),
                      rows: employeesToExport.take(10).map((employee) {
                        return DataRow(
                          cells: selectedFields.map((fieldKey) {
                            final value =
                                EmployeeReportService.formatFieldValue(
                                    employee, fieldKey);
                            return DataCell(Text(value));
                          }).toList(),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
              if (employeesToExport.length > 10)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Showing first 10 of ${employeesToExport.length} employees',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEmployeePreview() {
    final isFiltered =
        widget.filteredEmployees.length != widget.employees.length;
    final excludedEmployees = widget.employees
        .where((emp) => !widget.filteredEmployees.contains(emp))
        .toList();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Container(
          width: 700,
          constraints: const BoxConstraints(maxHeight: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: includeFiltered && isFiltered
                      ? Colors.orange[50]
                      : Colors.purple[50],
                  border: Border(
                    bottom: BorderSide(
                      color: includeFiltered && isFiltered
                          ? Colors.orange[200]!
                          : Colors.purple[200]!,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                includeFiltered && isFiltered
                                    ? Icons.filter_alt
                                    : Icons.people,
                                color: includeFiltered && isFiltered
                                    ? Colors.orange[700]
                                    : Colors.purple[700],
                              ),
                              const SizedBox(width: 8),
                              Text(
                                includeFiltered && isFiltered
                                    ? 'Filtered Employees List'
                                    : 'All Employees List',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${employeesToExport.length} ${employeesToExport.length == 1 ? 'employee' : 'employees'} will be included in the report',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: DefaultTabController(
                  length: isFiltered ? 2 : 1,
                  child: Column(
                    children: [
                      if (isFiltered)
                        TabBar(
                          labelColor: Colors.orange[700],
                          unselectedLabelColor: Colors.grey[600],
                          indicatorColor: Colors.orange[700],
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
                      Expanded(
                        child: isFiltered
                            ? TabBarView(
                                children: [
                                  _buildEmployeeList(
                                      employeesToExport, Colors.green, true),
                                  _buildEmployeeList(
                                      excludedEmployees, Colors.red, false),
                                ],
                              )
                            : _buildEmployeeList(
                                employeesToExport, Colors.purple, true),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmployeeList(
      List<UserModel> employees, Color color, bool isIncluded) {
    if (employees.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No employees',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    // Sort employees by name
    final sortedEmployees = List<UserModel>.from(employees)
      ..sort((a, b) => a.fullName.compareTo(b.fullName));

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          color: color.withOpacity(0.1),
          child: Row(
            children: [
              Icon(
                isIncluded ? Icons.check_circle : Icons.cancel,
                color: color,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                isIncluded
                    ? 'These employees will be included in the report'
                    : 'These employees will NOT be included in the report',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: sortedEmployees.length,
            itemBuilder: (context, index) {
              final employee = sortedEmployees[index];
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                child: ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    backgroundColor: color.withOpacity(0.2),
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
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${employee.jobTitle}${employee.club != null && employee.club!.isNotEmpty ? ' • ${employee.club}' : ''}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (!employee.isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.red[100],
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'INACTIVE',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.red[900],
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      Text(
                        '#${employee.employeeNumber}',
                        style: TextStyle(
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
}
