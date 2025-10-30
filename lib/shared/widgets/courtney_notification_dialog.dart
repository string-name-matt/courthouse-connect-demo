import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CourtneyNotificationDialog extends StatelessWidget {
  final String message;

  const CourtneyNotificationDialog({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(horizontal: isMobile ? 16 : 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Courtney avatar
            Image.asset(
              'assets/images/courtney_solution_small.png',
              width: 80,
              height: 80,
            ),
            const SizedBox(height: 16),
            // RPG-style message
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.robotoMono(
                fontSize: 16,
                color: Colors.blueGrey[800],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text("Okay"),
            ),
          ],
        ),
      ),
    );
  }
}
