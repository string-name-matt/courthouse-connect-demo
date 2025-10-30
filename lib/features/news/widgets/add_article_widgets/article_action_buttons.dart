import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

class ArticleActionButtons extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  const ArticleActionButtons({
    super.key,
    required this.isLoading,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        OutlinedButton(
          onPressed: onCancel,
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: Colors.blueGrey[400]!),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.0),
            ),
          ),
          child: Text(
            'Cancel',
            style: GoogleFonts.roboto(
              fontSize: 16,
              color: Colors.blueGrey[700],
            ),
          ),
        ),
        const SizedBox(width: 16),
        ElevatedButton(
          onPressed: isLoading ? null : onSubmit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueGrey[800],
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.0),
            ),
            elevation: 4,
          ),
          child: isLoading
              ? SizedBox(
                  height: 20,
                  width: 20,
                  child: Lottie.asset(
                    'assets/lottie/loading_spinner.json',
                    repeat: true,
                    animate: true,
                  ),
                )
              : Text(
                  'Post',
                  style: GoogleFonts.roboto(fontSize: 16),
                ),
        ),
      ],
    );
  }
}
