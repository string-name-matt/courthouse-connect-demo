import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // ✅ NEW
import 'package:flutter_quill/flutter_quill.dart' as quill; // ✅ NEW
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/authentication/providers/auth_provider.dart';
import 'features/authentication/screens/login_screen.dart';
import 'features/home/main/main_screen.dart';
import 'main.dart';
import 'shared/themes/theme.dart'; // Import the theme

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey,
      title: 'Courthouse Connect',
      theme: appTheme,

      // ✅ Add these two lines:
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        quill.FlutterQuillLocalizations.delegate,
        // Required for flutter_quill_extensions
      ],
      supportedLocales: const [
        Locale('en'), // Add more if needed
      ],

      home: authState.when(
        data: (user) {
          if (user != null) {
            return const MainScreen();
          } else {
            return const LoginScreen();
          }
        },
        loading: () => const Scaffold(
          body: Center(
            child: CircularProgressIndicator(color: Colors.blueGrey),
          ),
        ),
        error: (error, stack) => Scaffold(
          body: Center(child: Text('Error: $error')),
        ),
      ),
    );
  }
}
