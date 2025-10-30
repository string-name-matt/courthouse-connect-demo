import 'dart:html' as html;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'authorized_users_repo.dart';

class VersionCheckService {
  /// Called when Firestore listener detects `needsUpdate == true`
  static void promptForManualUpdate(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth <= 768;

    // Immediately mark the update as "seen"
    try {
      final repo = AuthorizedUsersRepo();
      await repo.upsertUserProfile(
        user.uid,
        {'needsUpdate': false},
        legacyEmailLower: user.email?.toLowerCase(),
      );
      print('✅ needsUpdate flag cleared in Firestore.');
    } catch (e) {
      print('❌ Error clearing needsUpdate flag: $e');
    }

    // Determine correct shortcut based on platform
    final isMac =
        html.window.navigator.platform?.toLowerCase().contains('mac') ?? false;
    final shortcut = isMac ? 'Cmd + Shift + R' : 'Ctrl + Shift + R';

    final text = isMobile
        ? 'A new version is available. Please close and reopen the app to refresh.'
        : 'A new version is available. Press $shortcut to refresh.';

    final snackBar = SnackBar(
      content: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: Colors.amberAccent, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
      duration: const Duration(minutes: 5),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.all(16),
      backgroundColor: Colors.blueGrey[900],
      action: SnackBarAction(
        label: 'Dismiss',
        textColor: Colors.amberAccent,
        onPressed: () {},
      ),
    );

    ScaffoldMessenger.of(context).showSnackBar(snackBar);
  }

  /// Clears cache and reloads app with cache-busting URL
  static Future<void> forceAppRefresh() async {
    print('🧹 Clearing browser caches...');
    try {
      // Unregister the service worker first
      final registrations =
          await html.window.navigator.serviceWorker?.getRegistrations();
      if (registrations != null) {
        for (final reg in registrations) {
          await reg.unregister();
          print('🧼 Service worker unregistered');
        }
      }

      // Then clear browser caches
      final keys = await html.window.caches?.keys();
      for (final key in keys) {
        await html.window.caches?.delete(key);
        print('✅ Deleted cache: $key');
      }

      // Full reload with version busting
      final cleanUrl = html.window.location.href.split('?').first;
      final newUrl = '$cleanUrl?v=${DateTime.now().millisecondsSinceEpoch}';
      html.window.location.assign(newUrl);
    } catch (e) {
      print('❌ Error during force refresh: $e');
      html.window.location.reload();
    }
  }

  /// Optional post-refresh success message
  static void showSuccessToast(BuildContext context) {
    final messageShown = html.window.localStorage['appUpdated'] == 'true';
    if (messageShown) {
      html.window.localStorage.remove('appUpdated');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ App updated successfully.'),
          duration: Duration(seconds: 3),
          backgroundColor: Colors.green,
        ),
      );
    }
  }
}
