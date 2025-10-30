import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:multi_select_flutter/dialog/multi_select_dialog_field.dart';
import 'package:multi_select_flutter/util/multi_select_item.dart';

import '../../../authentication/providers/user_provider.dart';

class JobTitleSelector extends ConsumerWidget {
  final List<String> selectedTargets;
  final List<String> allJobTitles;
  final List<String> specialTargets;
  final String? selectedClub;
  final void Function(String?) onClubChanged;
  final void Function(List<String>) onTargetsChanged;

  const JobTitleSelector({
    super.key,
    required this.selectedTargets,
    required this.allJobTitles,
    required this.specialTargets,
    required this.selectedClub,
    required this.onClubChanged,
    required this.onTargetsChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userDataProvider).asData?.value;
    final isAdmin = user?.isAdmin ?? false;
    final isClubDirector =
        (user?.jobTitle ?? '').toLowerCase() == 'club director';

    final List<MultiSelectItem<String>> items = [
      ...specialTargets.map((t) => MultiSelectItem(t, t)),
      ...allJobTitles.map((t) => MultiSelectItem(t, t)),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isAdmin) ...[
          Text(
            "Select Club (Optional)",
            style: GoogleFonts.roboto(
              fontSize: 16,
              color: Colors.blueGrey[800],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: selectedClub,
            decoration: InputDecoration(
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text("General (All Clubs)")),
              DropdownMenuItem(value: "All Clubs", child: Text("All Clubs")),
              DropdownMenuItem(value: "Keizer", child: Text("Keizer")),
              DropdownMenuItem(value: "Lancaster", child: Text("Lancaster")),
              DropdownMenuItem(value: "South", child: Text("South")),
              DropdownMenuItem(value: "West Salem", child: Text("West Salem")),
              DropdownMenuItem(
                  value: "Battle Creek", child: Text("Battle Creek")),
            ],
            onChanged: onClubChanged,
          ),
          const SizedBox(height: 16),
        ] else if (isClubDirector) ...[
          Text(
            "Posting to: ${user?.club ?? 'Unknown'} Club",
            style: GoogleFonts.roboto(
              fontSize: 16,
              color: Colors.blueGrey[800],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(
          "Target Audience (Optional)",
          style: GoogleFonts.roboto(
            fontSize: 16,
            color: Colors.blueGrey[800],
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        MultiSelectDialogField(
          items: items,
          initialValue: selectedTargets,
          title: Text(
            "Select Target Audience",
            style:
                GoogleFonts.roboto(fontSize: 16, color: Colors.blueGrey[800]),
          ),
          buttonText: Text(
            "Select Targets",
            style:
                GoogleFonts.roboto(fontSize: 14, color: Colors.blueGrey[700]),
          ),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.blueGrey[200]!),
            borderRadius: BorderRadius.circular(8),
          ),
          dialogHeight: 400,
          dialogWidth: 450,
          onConfirm: (selected) {
            if (selected.contains("All") && !selectedTargets.contains("All")) {
              onTargetsChanged(["All"]);
            } else if (selected.isNotEmpty && selectedTargets.contains("All")) {
              onTargetsChanged(
                  selected.where((item) => item != "All").toList());
            } else {
              onTargetsChanged(selected);
            }
          },
        ),
      ],
    );
  }
}
