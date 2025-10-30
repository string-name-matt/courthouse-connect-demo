import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'job_title_selector.dart';

class ArticleTargetingCard extends StatelessWidget {
  final List<String> selectedTargets;
  final List<String> allJobTitles;
  final List<String> specialTargets;
  final String? selectedClub;
  final void Function(String?) onClubChanged;
  final void Function(List<String>) onTargetsChanged;

  const ArticleTargetingCard({
    super.key,
    required this.selectedTargets,
    required this.allJobTitles,
    required this.specialTargets,
    required this.selectedClub,
    required this.onClubChanged,
    required this.onTargetsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Targeting',
              style: GoogleFonts.roboto(
                fontSize: 18,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            JobTitleSelector(
              selectedTargets: selectedTargets,
              allJobTitles: allJobTitles,
              specialTargets: specialTargets,
              selectedClub: selectedClub,
              onClubChanged: onClubChanged,
              onTargetsChanged: onTargetsChanged,
            ),
          ],
        ),
      ),
    );
  }
}
