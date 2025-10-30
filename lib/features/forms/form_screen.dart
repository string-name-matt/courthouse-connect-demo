// lib/features/forms/screens/form_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../utils/utils.dart';
import 'screens/forms_section.dart';

class FormScreen extends ConsumerWidget {
  final ValueNotifier<int>? selectedIndexNotifier;
  final bool isEmbedded; // Add this line

  const FormScreen({Key? key, this.selectedIndexNotifier, this.isEmbedded = false})
      : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    double horizontalPadding = isMobile(context)
        ? MediaQuery.of(context).size.width * 0.05
        : MediaQuery.of(context).size.width * 0.1;

    // Build the main content
    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header Section: Only show if not on mobile and not embedded
        if (!isMobile(context) && !isEmbedded)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            decoration: BoxDecoration(
              color: Colors.blueGrey[50],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: isMobile(context)
                  ? const EdgeInsets.only(top: 20.0, bottom: 20, left: 20)
                  : const EdgeInsets.only(top: 30.0, bottom: 30, left: 120),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(Icons.description,
                      size: isMobile(context) ? 40 : 50,
                      color: Colors.blueGrey[800]), // Form Icon
                  const SizedBox(width: 12),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'EMPLOYEE ',
                          style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w800,
                            color: Colors.blueGrey,
                            fontSize: isMobile(context)
                                ? 22
                                : 30, // Adjust font size for mobile/desktop
                          ),
                        ),
                        TextSpan(
                          text: 'FORMS',
                          style: GoogleFonts.roboto(
                            color: Colors.blueGrey,
                            fontSize: isMobile(context)
                                ? 22
                                : 30, // Adjust font size for mobile/desktop
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16.0),
        // Embedding the FormSection widget here
        Expanded(
          child: FormSection(selectedIndexNotifier: selectedIndexNotifier),
        ),
      ],
    );

    // Return content with or without Scaffold
    if (isEmbedded) {
      return content;
    } else {
      return Scaffold(
        body: content,
      );
    }
  }
}
