// lib/features/forms/screens/form_submissions_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../utils/utils.dart';
import '../form_submissions/form_submission_list_widget.dart';

class FormSubmissionsScreen extends ConsumerWidget {
  const FormSubmissionsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    double horizontalPadding = isMobile(context)
        ? MediaQuery.of(context).size.width * 0.05
        : MediaQuery.of(context).size.width * 0.1;

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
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
                  Icon(
                    Icons.assignment_turned_in, // Form Submission Icon
                    size: isMobile(context) ? 40 : 50,
                    color: Colors.blueGrey[800],
                  ),
                  const SizedBox(width: 12),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: 'FORM ',
                          style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w800,
                            color: Colors.blueGrey,
                            fontSize: isMobile(context) ? 22 : 30,
                          ),
                        ),
                        TextSpan(
                          text: 'SUBMISSIONS',
                          style: GoogleFonts.roboto(
                            color: Colors.blueGrey,
                            fontSize: isMobile(context) ? 22 : 30,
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
          // Embedding the FormSubmissionListWidget here
          const Expanded(child: FormSubmissionListWidget()),
        ],
      ),
    );
  }
}
