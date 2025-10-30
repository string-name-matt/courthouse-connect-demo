import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Colors.blueGrey,
    brightness: Brightness.light,
  ),
  scaffoldBackgroundColor: Colors.blueGrey[50],

  // Set Roboto as the default text style
  textTheme: GoogleFonts.interTextTheme(
    const TextTheme(
      bodyMedium: TextStyle(),
      bodyLarge: TextStyle(),
      headlineSmall: TextStyle(),
      headlineMedium: TextStyle(),
      headlineLarge: TextStyle(),
    ),
  ),

  // Input field input styles
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: Colors.blueGrey[400]!),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: Colors.blueGrey[700]!, width: 2),
    ),
    labelStyle: GoogleFonts.inter(color: Colors.blueGrey[800]),
  ),

  // Button styles
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.blueGrey[700],
      textStyle: GoogleFonts.inter(color: Colors.white),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      // foregroundColor: Colors.white,
      textStyle: GoogleFonts.inter(),
    ),
  ),

  // Floating Action Button theme
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    backgroundColor: Colors.blueGrey[600],
    foregroundColor: Colors.white,
  ),
);
