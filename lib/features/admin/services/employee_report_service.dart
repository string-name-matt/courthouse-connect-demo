import 'dart:convert';
import 'dart:html' as html;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/user_model.dart';

class EmployeeReportField {
  final String key;
  final String displayName;
  final String description;
  final bool isDefault;

  const EmployeeReportField({
    required this.key,
    required this.displayName,
    required this.description,
    this.isDefault = false,
  });
}

class EmployeeReportService {
  static const List<EmployeeReportField> availableFields = [
    EmployeeReportField(
      key: 'employeeNumber',
      displayName: 'Employee Number',
      description: 'Unique employee identifier',
      isDefault: true,
    ),
    EmployeeReportField(
      key: 'firstName',
      displayName: 'First Name',
      description: 'Employee first name',
      isDefault: true,
    ),
    EmployeeReportField(
      key: 'lastName',
      displayName: 'Last Name',
      description: 'Employee last name',
      isDefault: true,
    ),
    EmployeeReportField(
      key: 'email',
      displayName: 'Email Address',
      description: 'Primary email address',
      isDefault: true,
    ),
    EmployeeReportField(
      key: 'jobTitle',
      displayName: 'Job Title',
      description: 'Current position/role',
      isDefault: true,
    ),
    EmployeeReportField(
      key: 'phone',
      displayName: 'Phone Number',
      description: 'Contact phone number',
    ),
    EmployeeReportField(
      key: 'dob',
      displayName: 'Date of Birth',
      description: 'Employee birth date',
    ),
    EmployeeReportField(
      key: 'hireDate',
      displayName: 'Hire Date',
      description: 'Date employee was hired',
    ),
    EmployeeReportField(
      key: 'benefitTier',
      displayName: 'Benefit Tier',
      description: 'Employee benefit tier level',
    ),
    EmployeeReportField(
      key: 'isActive',
      displayName: 'Active Status',
      description: 'Whether employee is currently active',
    ),
    EmployeeReportField(
      key: 'isAdmin',
      displayName: 'Admin Status',
      description: 'Whether employee has admin privileges',
    ),
    EmployeeReportField(
      key: 'isInstructor',
      displayName: 'Instructor Status',
      description: 'Whether employee is an instructor',
    ),
    EmployeeReportField(
      key: 'isClubDirector',
      displayName: 'Club Director Status',
      description: 'Whether employee is a club director',
    ),
    EmployeeReportField(
      key: 'isMarketing',
      displayName: 'Marketing Team',
      description: 'Whether employee is on marketing team',
    ),
    EmployeeReportField(
      key: 'managerForms',
      displayName: 'Manager Forms Access',
      description: 'Whether employee can access manager forms',
    ),
    EmployeeReportField(
      key: 'lastActiveTime',
      displayName: 'Last Activity',
      description: 'Last time employee was active in system',
    ),
    EmployeeReportField(
      key: 'classesTaught',
      displayName: 'Classes Taught',
      description: 'List of classes employee teaches',
    ),
    EmployeeReportField(
      key: 'club',
      displayName: 'Club/Location',
      description: 'Primary club or location assignment',
    ),
    EmployeeReportField(
      key: 'betaTester',
      displayName: 'Beta Tester',
      description: 'Whether employee is a beta tester',
    ),
    EmployeeReportField(
      key: 'requiresPasswordChange',
      displayName: 'Password Change Required',
      description: 'Whether employee needs to change password',
    ),
  ];

  static List<EmployeeReportField> getDefaultFields() {
    return availableFields.where((field) => field.isDefault).toList();
  }

  static String formatFieldValue(UserModel employee, String fieldKey) {
    switch (fieldKey) {
      case 'employeeNumber':
        return employee.employeeNumber.toString();
      case 'firstName':
        return employee.firstName;
      case 'lastName':
        return employee.lastName;
      case 'email':
        return employee.email;
      case 'jobTitle':
        return employee.jobTitle;
      case 'phone':
        return employee.phone;
      case 'dob':
        return employee.dob ?? '';
      case 'hireDate':
        return employee.hireDate ?? '';
      case 'benefitTier':
        return employee.benefitTier ?? '';
      case 'isActive':
        return employee.isActive ? 'Active' : 'Inactive';
      case 'isAdmin':
        return employee.isAdmin ? 'Yes' : 'No';
      case 'isInstructor':
        return employee.isInstructor ? 'Yes' : 'No';
      case 'isClubDirector':
        return employee.isClubDirector ? 'Yes' : 'No';
      case 'isMarketing':
        return employee.isMarketing ? 'Yes' : 'No';
      case 'managerForms':
        return employee.managerForms ? 'Yes' : 'No';
      case 'lastActiveTime':
        if (employee.lastActiveTime == null) return 'Never';
        return DateFormat('MM/dd/yyyy HH:mm').format(employee.lastActiveTime!);
      case 'classesTaught':
        return employee.classesTaught.join(', ');
      case 'club':
        return employee.club ?? '';
      case 'betaTester':
        return employee.betaTester ? 'Yes' : 'No';
      case 'requiresPasswordChange':
        return employee.requiresPasswordChange ? 'Yes' : 'No';
      default:
        return '';
    }
  }

  static Future<void> generateCSVReport({
    required List<UserModel> employees,
    required List<String> selectedFields,
    required String reportName,
    required BuildContext context,
  }) async {
    try {
      // Create CSV content
      final buffer = StringBuffer();

      // Add header row
      final headers = selectedFields.map((fieldKey) {
        final field = availableFields.firstWhere((f) => f.key == fieldKey);
        return '"${field.displayName}"';
      }).join(',');
      buffer.writeln(headers);

      // Add data rows
      for (final employee in employees) {
        final row = selectedFields.map((fieldKey) {
          final value = formatFieldValue(employee, fieldKey);
          return '"${value.replaceAll('"', '""')}"'; // Escape quotes
        }).join(',');
        buffer.writeln(row);
      }

      // Generate filename with timestamp
      final timestamp =
          DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final filename = '${reportName}_$timestamp.csv';

      if (kIsWeb) {
        // Web download
        final bytes = utf8.encode(buffer.toString());
        final blob = html.Blob([bytes], 'text/csv');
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

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Report "$filename" downloaded successfully!'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating report: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  static Future<void> generateGoogleSheetsReport({
    required List<UserModel> employees,
    required List<String> selectedFields,
    required String reportName,
    required BuildContext context,
  }) async {
    try {
      // For now, we'll create a formatted CSV that can be easily imported to Google Sheets
      // In the future, this could integrate with Google Sheets API

      final buffer = StringBuffer();
      buffer.writeln('# $reportName');
      buffer.writeln(
          '# Generated on: ${DateFormat('MMMM dd, yyyy \'at\' HH:mm').format(DateTime.now())}');
      buffer.writeln('# Total Employees: ${employees.length}');
      buffer.writeln('');

      // Add header row
      final headers = selectedFields.map((fieldKey) {
        final field = availableFields.firstWhere((f) => f.key == fieldKey);
        return field.displayName;
      }).join('\t'); // Tab-separated for better Google Sheets import
      buffer.writeln(headers);

      // Add data rows
      for (final employee in employees) {
        final row = selectedFields.map((fieldKey) {
          return formatFieldValue(employee, fieldKey);
        }).join('\t');
        buffer.writeln(row);
      }

      // Generate filename
      final timestamp =
          DateFormat('yyyy-MM-dd_HH-mm-ss').format(DateTime.now());
      final filename = '${reportName}_GoogleSheets_$timestamp.tsv';

      if (kIsWeb) {
        final bytes = utf8.encode(buffer.toString());
        final blob = html.Blob([bytes], 'text/tab-separated-values');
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
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Report "$filename" downloaded!'),
              const SizedBox(height: 4),
              const Text(
                'Open in Google Sheets and use "File > Import" to load this data.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error generating Google Sheets report: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  static Map<String, dynamic> getReportSummary(List<UserModel> employees) {
    final totalEmployees = employees.length;
    final activeEmployees = employees.where((e) => e.isActive).length;
    final inactiveEmployees = totalEmployees - activeEmployees;
    final adminCount = employees.where((e) => e.isAdmin).length;
    final instructorCount = employees.where((e) => e.isInstructor).length;

    final departmentCounts = <String, int>{};
    for (final employee in employees) {
      final dept = employee.jobTitle.isEmpty ? 'Unknown' : employee.jobTitle;
      departmentCounts[dept] = (departmentCounts[dept] ?? 0) + 1;
    }

    final tierCounts = <String, int>{};
    for (final employee in employees) {
      final tier = employee.benefitTier?.isEmpty ?? true
          ? 'No Tier'
          : employee.benefitTier!;
      tierCounts[tier] = (tierCounts[tier] ?? 0) + 1;
    }

    return {
      'totalEmployees': totalEmployees,
      'activeEmployees': activeEmployees,
      'inactiveEmployees': inactiveEmployees,
      'adminCount': adminCount,
      'instructorCount': instructorCount,
      'departmentCounts': departmentCounts,
      'tierCounts': tierCounts,
    };
  }
}
