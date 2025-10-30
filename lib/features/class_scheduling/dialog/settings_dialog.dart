import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../authentication/providers/user_provider.dart';

/// A dialog widget to display and manage instructor settings with a premium design.
class SettingsDialog extends ConsumerWidget {
  const SettingsDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);

    return userData.when(
      data: (user) {
        if (user == null) {
          return AlertDialog(
            title: const Text('Error'),
            content: const Text('No user data available.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        }

        // Placeholder state for settings (can be replaced with actual state management later)
        bool smsNotifications = true;
        bool emailNotifications = false;
        bool darkMode = false;
        bool profilePublic = true;

        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          elevation: 8.0,
          backgroundColor: Colors.white,
          child: Container(
            width: 500, // Consistent premium size
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.blueGrey[50]!, Colors.white],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  spreadRadius: 5,
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Settings',
                      style: GoogleFonts.roboto(
                        fontWeight: FontWeight.w900,
                        color: Colors.blueGrey[900],
                        fontSize: 28,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.blueGrey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Notification Settings
                Text(
                  'Notifications',
                  style: GoogleFonts.roboto(
                    fontSize: 18,
                    color: Colors.blueGrey[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSwitchSetting(
                  context,
                  'SMS Notifications for Sub Requests',
                  'Receive instant SMS alerts for sub requests and urgent updates.',
                  smsNotifications,
                  (value) => smsNotifications = value,
                ),
                _buildSwitchSetting(
                  context,
                  'Email Notifications',
                  'Receive detailed email updates for classes and requests.',
                  emailNotifications,
                  (value) => emailNotifications = value,
                ),
                const SizedBox(height: 24),
                // Appearance Settings
                Text(
                  'Appearance',
                  style: GoogleFonts.roboto(
                    fontSize: 18,
                    color: Colors.blueGrey[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                _buildSwitchSetting(
                  context,
                  'Dark Mode',
                  'Switch to a dark theme for a premium night-time experience.',
                  darkMode,
                  (value) => darkMode = value,
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => AlertDialog(
        title: const Text('Error'),
        content: Text('Error loading settings: $error'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  /// Helper method to build a switch setting row.
  Widget _buildSwitchSetting(
    BuildContext context,
    String title,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    color: Colors.blueGrey[900],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: Colors.blueGrey[500],
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (newValue) {
              onChanged(newValue);
            },
            activeColor: Colors.blueGrey[700],
            activeTrackColor: Colors.blueGrey[200],
            inactiveThumbColor: Colors.grey[400],
            inactiveTrackColor: Colors.grey[300],
          ),
        ],
      ),
    );
  }
}
