// lib/features/home/providers/recent_visits_provider.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recent_visit_model.dart';

class RecentVisitsNotifier extends StateNotifier<List<RecentVisit>> {
  RecentVisitsNotifier() : super([]) {
    _loadFromStorage();
  }

  static const int maxVisits = 4;
  static const String _storageKey = 'recent_visits';

  // Screen mapping for titles and icons
  static const Map<int, Map<String, dynamic>> screenMapping = {
    0: {'title': 'Home', 'icon': Icons.home},
    1: {'title': 'Directory', 'icon': Icons.people},
    2: {'title': 'Chat', 'icon': Icons.chat},
    3: {'title': 'Forms', 'icon': Icons.description},
    4: {'title': 'Profile', 'icon': Icons.person},
    5: {'title': 'Courtney\'s Corner', 'icon': Icons.help},
    6: {'title': 'Instructor Dashboard', 'icon': Icons.school},
    7: {'title': 'Admin Dashboard', 'icon': Icons.admin_panel_settings},
    8: {'title': 'Form Submissions', 'icon': Icons.inbox},
    9: {'title': 'Flagged Submissions', 'icon': Icons.flag},
    10: {'title': 'Maintenance Board', 'icon': Icons.build},
    11: {'title': 'Employee Management', 'icon': Icons.manage_accounts},
    12: {'title': 'Marketing Board', 'icon': Icons.campaign},
    13: {'title': 'Class Schedule', 'icon': Icons.schedule},
    14: {'title': 'NFL Pool', 'icon': Icons.sports_football},
    15: {'title': 'HR Board', 'icon': Icons.people_alt},
    17: {'title': 'Development Board', 'icon': Icons.developer_board},
  };

  void addVisit(int screenIndex) {
    // Don't track home screen visits
    if (screenIndex == 0) return;

    final screenInfo = screenMapping[screenIndex];
    if (screenInfo == null) return;

    final newVisit = RecentVisit(
      title: screenInfo['title'] as String,
      icon: screenInfo['icon'] as IconData,
      screenIndex: screenIndex,
      visitedAt: DateTime.now(),
    );

    // Remove existing visit to same screen if it exists
    final updatedList = state.where((visit) => visit.screenIndex != screenIndex).toList();
    
    // Add new visit at the beginning
    updatedList.insert(0, newVisit);
    
    // Keep only the most recent visits (up to maxVisits)
    if (updatedList.length > maxVisits) {
      updatedList.removeRange(maxVisits, updatedList.length);
    }
    
    state = updatedList;
    _saveToStorage();
  }

  void clearVisits() {
    state = [];
    _saveToStorage();
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedData = prefs.getString(_storageKey);
      
      if (storedData != null) {
        final List<dynamic> jsonList = jsonDecode(storedData);
        final visits = jsonList
            .map((json) => RecentVisit.fromJson(json as Map<String, dynamic>))
            .toList();
        state = visits;
      }
    } catch (e) {
      // If there's an error loading, just start with empty list
      state = [];
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = state.map((visit) => visit.toJson()).toList();
      await prefs.setString(_storageKey, jsonEncode(jsonList));
    } catch (e) {
      // Fail silently if we can't save
    }
  }
}

final recentVisitsProvider = StateNotifierProvider<RecentVisitsNotifier, List<RecentVisit>>((ref) {
  return RecentVisitsNotifier();
});