// lib/features/home/models/recent_visit_model.dart

import 'package:flutter/material.dart';

class RecentVisit {
  final String title;
  final IconData icon;
  final int screenIndex;
  final DateTime visitedAt;

  const RecentVisit({
    required this.title,
    required this.icon,
    required this.screenIndex,
    required this.visitedAt,
  });

  RecentVisit copyWith({
    String? title,
    IconData? icon,
    int? screenIndex,
    DateTime? visitedAt,
  }) {
    return RecentVisit(
      title: title ?? this.title,
      icon: icon ?? this.icon,
      screenIndex: screenIndex ?? this.screenIndex,
      visitedAt: visitedAt ?? this.visitedAt,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecentVisit &&
          runtimeType == other.runtimeType &&
          screenIndex == other.screenIndex;

  @override
  int get hashCode => screenIndex.hashCode;

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'screenIndex': screenIndex,
      'visitedAt': visitedAt.millisecondsSinceEpoch,
    };
  }

  factory RecentVisit.fromJson(Map<String, dynamic> json) {
    final screenIndex = json['screenIndex'] as int;
    final iconData = _getIconForScreen(screenIndex);
    
    return RecentVisit(
      title: json['title'] as String,
      icon: iconData,
      screenIndex: screenIndex,
      visitedAt: DateTime.fromMillisecondsSinceEpoch(json['visitedAt'] as int),
    );
  }

  static IconData _getIconForScreen(int screenIndex) {
    // Screen mapping for icons - matches the provider mapping
    const screenIcons = {
      0: Icons.home,
      1: Icons.people,
      2: Icons.chat,
      3: Icons.description,
      4: Icons.person,
      5: Icons.help,
      6: Icons.school,
      7: Icons.admin_panel_settings,
      8: Icons.inbox,
      9: Icons.flag,
      10: Icons.build,
      11: Icons.manage_accounts,
      12: Icons.campaign,
      13: Icons.schedule,
      14: Icons.sports_football,
    };
    
    return screenIcons[screenIndex] ?? Icons.help;
  }

  @override
  String toString() {
    return 'RecentVisit{title: $title, screenIndex: $screenIndex, visitedAt: $visitedAt}';
  }
}