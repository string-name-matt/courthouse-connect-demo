// lib/utils/fcm_utils.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../services/authorized_users_repo.dart';

class FCMUtils {
  static Future<void> initializeFCM(String userEmail) async {
    try {
      print('Starting FCM initialization for user: $userEmail');
      FirebaseMessaging messaging = FirebaseMessaging.instance;

      // Request permission for notifications (iOS requires this, web requires it too)
      print('Requesting notification permissions...');
      NotificationSettings settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        print('User granted permission for notifications');
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        print('User granted provisional permission for notifications');
      } else {
        print('User declined or has not accepted permission');
        return; // Exit if permission is not granted
      }

      // Get the FCM token
      print('Fetching FCM token...');
      String? token;
      if (kIsWeb) {
        // On web, pass the VAPID key
        token = await messaging.getToken(
          vapidKey:
              'BG2KFUleWmGDCeR5LW5stROmoYRW51qCSQIklZFaQbgQLe9ivtRkAyNh59dxNSXSK4uPCOKaY5focyrtNcj2bOc',
        );
      } else {
        // On mobile, no VAPID key is needed
        token = await messaging.getToken();
      }

      if (token != null) {
        // Store the token in Firestore under the user's document using UID
        final currentUser = FirebaseAuth.instance.currentUser;
        if (currentUser != null) {
          final uid = currentUser.uid;
          final emailLower = currentUser.email?.toLowerCase();
          
          print('Saving FCM token to Firestore for user: $userEmail (UID: $uid)');
          
          final base = FirebaseFirestore.instance
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('authorized_users');
              
          // Primary write to UID doc
          final uidRef = base.doc(uid);
          await uidRef.set({'fcmToken': token}, SetOptions(merge: true));
          
          // TODO(uid-migration): remove legacy email mirror once dualWriteDuringMigration=false
          if (AuthorizedUsersRepo.dualWriteDuringMigration && emailLower != null) {
            final legacyRef = base.doc(emailLower);
            await legacyRef.set({'fcmToken': token}, SetOptions(merge: true));
          }
          
          print('FCM token saved to Firestore successfully');

          // Handle token refresh
          print('Setting up FCM token refresh listener...');
          messaging.onTokenRefresh.listen((newToken) async {
            try {
              print('FCM token refreshed: $newToken');
              
              // Primary write to UID doc
              await uidRef.set({'fcmToken': newToken}, SetOptions(merge: true));
              
              // TODO(uid-migration): remove legacy email mirror once dualWriteDuringMigration=false
              if (AuthorizedUsersRepo.dualWriteDuringMigration && emailLower != null) {
                final legacyRef = base.doc(emailLower);
                await legacyRef.set({'fcmToken': newToken}, SetOptions(merge: true));
              }
              
              print('Refreshed FCM token saved to Firestore');
            } catch (e) {
              print('Error updating FCM token on refresh: $e');
            }
          });
        }
      } else {
        print('Failed to fetch FCM token: token is null');
      }

      // Handle foreground messages
      print('Setting up foreground message listener...');
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        print("Received a foreground message: ${message.messageId}");
        print("Message data: ${message.data}");
        if (message.notification != null) {
          print(
              "Message notification: ${message.notification!.title} - ${message.notification!.body}");
          // You can show an in-app notification here (e.g., using a SnackBar or a custom dialog)
        }
      });

      // Handle messages when the app is opened from a terminated state
      print('Checking for initial message...');
      RemoteMessage? initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        print(
            "App opened from terminated state with message: ${initialMessage.messageId}");
        // Handle the initial message (e.g., navigate to a specific screen)
      }

      // Handle messages when the app is opened from the background
      print('Setting up message opened app listener...');
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        print("App opened from background with message: ${message.messageId}");
        // Handle the message (e.g., navigate to a specific screen)
      });
    } catch (e) {
      print('Error initializing FCM: $e');
      // Do not rethrow the error; let the app continue
    }
  }

  /// Prepares and sends a push notification (to be called by NotificationService)
  static Future<void> sendPushNotification({
    required String token,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    // This is just a placeholder, actual FCM send must happen via a trusted server or Cloud Function
    print("=== PUSH NOTIFICATION REQUEST ===");
    print("Token: $token");
    print("Title: $title");
    print("Body: $body");
    print("Data: $data");

    // Later you'll replace this with:
    // 1. HTTP POST to your Cloud Function
    // 2. Or call an HTTPS callable Cloud Function directly

    // This function is now ready to integrate
  }
}
