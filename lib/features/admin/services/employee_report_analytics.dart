import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/user_model.dart';
import 'employee_report_service.dart';

class ReportTemplate {
  final String id;
  final String name;
  final List<String> selectedFields;
  final DateTime createdAt;
  final String createdBy;
  final bool isPublic;
  final String description;

  ReportTemplate({
    required this.id,
    required this.name,
    required this.selectedFields,
    required this.createdAt,
    required this.createdBy,
    this.isPublic = false,
    this.description = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'selectedFields': selectedFields,
      'createdAt': createdAt.toIso8601String(),
      'createdBy': createdBy,
      'isPublic': isPublic,
      'description': description,
    };
  }

  factory ReportTemplate.fromMap(Map<String, dynamic> map) {
    return ReportTemplate(
      id: map['id'],
      name: map['name'],
      selectedFields: List<String>.from(map['selectedFields']),
      createdAt: DateTime.parse(map['createdAt']),
      createdBy: map['createdBy'],
      isPublic: map['isPublic'] ?? false,
      description: map['description'] ?? '',
    );
  }
}

class EmployeeReportAnalytics {
  static const String businessId = 'courthouse_club_fitness';

  // Enhanced analytics and insights
  static Map<String, dynamic> getAdvancedAnalytics(List<UserModel> employees) {
    final totalEmployees = employees.length;
    if (totalEmployees == 0) return {};

    // Demographics Analysis
    final ageGroups = <String, int>{};
    final departmentAnalysis = <String, Map<String, dynamic>>{};
    final tenureAnalysis = <String, int>{};
    final activityAnalysis = <String, int>{};
    
    final now = DateTime.now();
    
    for (final employee in employees) {
      // Age analysis (if DOB available)
      if (employee.dob != null && employee.dob!.isNotEmpty) {
        try {
          final birthDate = DateTime.parse(employee.dob!);
          final age = now.difference(birthDate).inDays ~/ 365;
          final ageGroup = _getAgeGroup(age);
          ageGroups[ageGroup] = (ageGroups[ageGroup] ?? 0) + 1;
        } catch (_) {}
      }
      
      // Department analysis
      final dept = employee.jobTitle.isEmpty ? 'Unknown' : employee.jobTitle;
      departmentAnalysis[dept] ??= {
        'total': 0,
        'active': 0,
        'admins': 0,
        'instructors': 0,
        'avgTenure': 0.0,
      };
      
      departmentAnalysis[dept]!['total'] = departmentAnalysis[dept]!['total'] + 1;
      if (employee.isActive) departmentAnalysis[dept]!['active']++;
      if (employee.isAdmin) departmentAnalysis[dept]!['admins']++;
      if (employee.isInstructor) departmentAnalysis[dept]!['instructors']++;
      
      // Tenure analysis
      if (employee.hireDate != null && employee.hireDate!.isNotEmpty) {
        try {
          final hireDate = DateTime.parse(employee.hireDate!);
          final tenure = now.difference(hireDate).inDays ~/ 365;
          final tenureGroup = _getTenureGroup(tenure);
          tenureAnalysis[tenureGroup] = (tenureAnalysis[tenureGroup] ?? 0) + 1;
        } catch (_) {}
      }
      
      // Activity analysis
      if (employee.lastActiveTime != null) {
        final daysSinceActive = now.difference(employee.lastActiveTime!).inDays;
        final activityGroup = _getActivityGroup(daysSinceActive);
        activityAnalysis[activityGroup] = (activityAnalysis[activityGroup] ?? 0) + 1;
      } else {
        activityAnalysis['Never logged in'] = (activityAnalysis['Never logged in'] ?? 0) + 1;
      }
    }

    // Calculate diversity metrics
    final tierDistribution = <String, int>{};
    final genderDistribution = <String, int>{}; // Would need gender field
    final locationDistribution = <String, int>{};
    
    for (final employee in employees) {
      // Benefit tier distribution
      final tier = employee.benefitTier?.isEmpty ?? true ? 'No Tier' : employee.benefitTier!;
      tierDistribution[tier] = (tierDistribution[tier] ?? 0) + 1;
      
      // Location distribution
      final location = employee.club?.isEmpty ?? true ? 'No Location' : employee.club!;
      locationDistribution[location] = (locationDistribution[location] ?? 0) + 1;
    }

    return {
      'totalEmployees': totalEmployees,
      'ageGroups': ageGroups,
      'departmentAnalysis': departmentAnalysis,
      'tenureAnalysis': tenureAnalysis,
      'activityAnalysis': activityAnalysis,
      'tierDistribution': tierDistribution,
      'locationDistribution': locationDistribution,
      'keyMetrics': {
        'activePercentage': (employees.where((e) => e.isActive).length / totalEmployees * 100).round(),
        'adminPercentage': (employees.where((e) => e.isAdmin).length / totalEmployees * 100).round(),
        'instructorPercentage': (employees.where((e) => e.isInstructor).length / totalEmployees * 100).round(),
        'recentActivity': employees.where((e) => 
          e.lastActiveTime != null && 
          now.difference(e.lastActiveTime!).inDays <= 30
        ).length,
      }
    };
  }

  static String _getAgeGroup(int age) {
    if (age < 25) return '18-24';
    if (age < 35) return '25-34';
    if (age < 45) return '35-44';
    if (age < 55) return '45-54';
    if (age < 65) return '55-64';
    return '65+';
  }

  static String _getTenureGroup(int years) {
    if (years < 1) return '< 1 year';
    if (years < 3) return '1-2 years';
    if (years < 5) return '3-4 years';
    if (years < 10) return '5-9 years';
    return '10+ years';
  }

  static String _getActivityGroup(int daysSince) {
    if (daysSince <= 7) return 'This week';
    if (daysSince <= 30) return 'This month';
    if (daysSince <= 90) return 'Last 3 months';
    if (daysSince <= 365) return 'This year';
    return 'Over 1 year ago';
  }

  // Report template management
  static Future<void> saveReportTemplate({
    required String name,
    required List<String> selectedFields,
    required String userEmail,
    String description = '',
    bool isPublic = false,
  }) async {
    try {
      final template = ReportTemplate(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        selectedFields: selectedFields,
        createdAt: DateTime.now(),
        createdBy: userEmail,
        isPublic: isPublic,
        description: description,
      );

      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .collection('report_templates')
          .doc(template.id)
          .set(template.toMap());
    } catch (e) {
      throw Exception('Failed to save report template: $e');
    }
  }

  static Future<List<ReportTemplate>> getReportTemplates({String? userEmail}) async {
    try {
      Query query = FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .collection('report_templates');

      if (userEmail != null) {
        // Get public templates and user's private templates
        final publicQuery = await query.where('isPublic', isEqualTo: true).get();
        final userQuery = await query.where('createdBy', isEqualTo: userEmail).get();
        
        final allDocs = [...publicQuery.docs, ...userQuery.docs];
        final uniqueDocs = Map<String, QueryDocumentSnapshot>.fromEntries(
          allDocs.map((doc) => MapEntry(doc.id, doc))
        ).values.toList();
        
        return uniqueDocs
            .map((doc) => ReportTemplate.fromMap(doc.data() as Map<String, dynamic>))
            .toList();
      } else {
        final snapshot = await query.where('isPublic', isEqualTo: true).get();
        return snapshot.docs
            .map((doc) => ReportTemplate.fromMap(doc.data() as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      throw Exception('Failed to get report templates: $e');
    }
  }

  static Future<void> deleteReportTemplate(String templateId) async {
    try {
      await FirebaseFirestore.instance
          .collection('businesses')
          .doc(businessId)
          .collection('report_templates')
          .doc(templateId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete report template: $e');
    }
  }

  // Generate executive summary report
  static String generateExecutiveSummary(List<UserModel> employees) {
    final analytics = getAdvancedAnalytics(employees);
    final totalEmployees = analytics['totalEmployees'] ?? 0;
    final keyMetrics = analytics['keyMetrics'] ?? {};
    
    final buffer = StringBuffer();
    buffer.writeln('EMPLOYEE DATABASE EXECUTIVE SUMMARY');
    buffer.writeln('Generated on: ${DateFormat('MMMM dd, yyyy \'at\' HH:mm').format(DateTime.now())}');
    buffer.writeln('=' * 50);
    buffer.writeln();
    
    buffer.writeln('OVERVIEW');
    buffer.writeln('Total Employees: $totalEmployees');
    buffer.writeln('Active Employees: ${keyMetrics['activePercentage']}%');
    buffer.writeln('Administrative Staff: ${keyMetrics['adminPercentage']}%');
    buffer.writeln('Certified Instructors: ${keyMetrics['instructorPercentage']}%');
    buffer.writeln('Recent Activity (30 days): ${keyMetrics['recentActivity']} employees');
    buffer.writeln();
    
    // Department breakdown
    final deptAnalysis = analytics['departmentAnalysis'] as Map<String, dynamic>? ?? {};
    if (deptAnalysis.isNotEmpty) {
      buffer.writeln('DEPARTMENT BREAKDOWN');
      deptAnalysis.entries.forEach((entry) {
        final dept = entry.key;
        final data = entry.value as Map<String, dynamic>;
        buffer.writeln('$dept: ${data['total']} employees (${data['active']} active)');
      });
      buffer.writeln();
    }
    
    // Activity insights
    final activityAnalysis = analytics['activityAnalysis'] as Map<String, int>? ?? {};
    if (activityAnalysis.isNotEmpty) {
      buffer.writeln('ACTIVITY INSIGHTS');
      activityAnalysis.entries.forEach((entry) {
        buffer.writeln('${entry.key}: ${entry.value} employees');
      });
      buffer.writeln();
    }
    
    buffer.writeln('This summary provides a high-level overview of your employee database.');
    buffer.writeln('For detailed reports, use the custom report builder.');
    
    return buffer.toString();
  }

  // Quick report presets
  static List<Map<String, dynamic>> getQuickReportPresets() {
    return [
      {
        'name': 'Basic Contact List',
        'description': 'Names, emails, and phone numbers',
        'fields': ['firstName', 'lastName', 'email', 'phoneNumber'],
        'icon': Icons.contacts,
      },
      {
        'name': 'HR Summary',
        'description': 'Key HR information and status',
        'fields': ['firstName', 'lastName', 'jobTitle', 'hireDate', 'benefitTier', 'isActive'],
        'icon': Icons.people,
      },
      {
        'name': 'Administrative Overview',
        'description': 'Admin and management roles',
        'fields': ['firstName', 'lastName', 'email', 'jobTitle', 'isAdmin', 'managerForms', 'isClubDirector'],
        'icon': Icons.admin_panel_settings,
      },
      {
        'name': 'Instructor Directory',
        'description': 'All instructor information',
        'fields': ['firstName', 'lastName', 'email', 'isInstructor', 'classesTaught', 'club'],
        'icon': Icons.school,
      },
      {
        'name': 'System Access Report',
        'description': 'Login and system access data',
        'fields': ['firstName', 'lastName', 'email', 'lastActiveTime', 'requiresPasswordChange', 'betaTester'],
        'icon': Icons.computer,
      },
      {
        'name': 'Complete Profile Export',
        'description': 'All available employee data',
        'fields': EmployeeReportService.availableFields.map((f) => f.key).toList(),
        'icon': Icons.storage,
      },
    ];
  }
}