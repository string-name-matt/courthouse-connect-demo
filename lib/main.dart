import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'firebase_options.dart';

// Background message handler for FCM
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Handle background messages
  print("Handling a background message: ${message.messageId}");
  print("Message data: ${message.data}");
  if (message.notification != null) {
    print(
        "Message notification: ${message.notification!.title} - ${message.notification!.body}");
  }
}

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  // Handle specific Flutter errors

  FlutterError.onError = (FlutterErrorDetails details) {
    if (details.exceptionAsString().contains(
        "The targeted input element must be the active input element")) {
      // Suppress this specific error
      return;
    }
    // Log all other errors normally
    FlutterError.presentError(details);
  };

  WidgetsFlutterBinding.ensureInitialized();

  dotenv.load(fileName: 'assets/keys.env');

  try {
    // Initialize Firebase
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Initialize Firebase Cloud Messaging
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  } catch (e) {
    // Log errors that occur during initialization
    debugPrint("Initialization failed: $e");
  }
  // Run the application
  runApp(const ProviderScope(child: MyApp()));
}
