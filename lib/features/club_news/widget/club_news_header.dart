import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../maintenance_board/dialogs/maintenance_queue_dialog.dart';
import '../../news/widgets/article_management_buttons.dart';

class ClubNewsHeader extends ConsumerStatefulWidget {
  final String selectedClub;
  final void Function(String) onClubChanged;

  const ClubNewsHeader({
    super.key,
    required this.selectedClub,
    required this.onClubChanged,
  });

  @override
  ConsumerState<ClubNewsHeader> createState() => _ClubNewsHeaderState();
}

class _ClubNewsHeaderState extends ConsumerState<ClubNewsHeader> {
  final GlobalKey _clubKey = GlobalKey();

  static const List<String> clubs = [
    "Club", // default for all club news
    "Keizer",
    "Lancaster",
    "South",
    "West Salem",
    "Battle Creek",
  ];

  void _showClubMenu(BuildContext context) async {
    final renderBox = _clubKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null) return;

    final offset = renderBox.localToGlobal(Offset.zero);

    final selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        offset.dx,
        offset.dy + renderBox.size.height,
        offset.dx,
        0,
      ),
      items: clubs.map((club) {
        return PopupMenuItem<String>(
          value: club,
          child: Text(club == "Club" ? "All Clubs" : club,
              style: const TextStyle(fontSize: 14)),
        );
      }).toList(),
    );

    if (selected != null) {
      widget.onClubChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Padding(
      padding: const EdgeInsets.only(top: 32, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Title + Dropdown
          GestureDetector(
            onTap: () => _showClubMenu(context),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Container(
                key: _clubKey,
                padding: const EdgeInsets.only(bottom: 4),
                decoration: const BoxDecoration(
                  border: Border(
                      bottom: BorderSide(color: Colors.blueGrey, width: 1.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Club or {Club} text
                    Text(
                      widget.selectedClub == "Club"
                          ? "Club "
                          : "${widget.selectedClub} ",
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 22,
                        fontWeight: FontWeight.w400,
                        color: Colors.blueGrey[800],
                      ),
                    ),
                    // News text
                    Text(
                      "News",
                      style: TextStyle(
                        fontSize: isMobile ? 16 : 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueGrey[500],
                      ),
                    ),
                    // Arrow Icon (right padding helps on mobile)
                    const SizedBox(width: 8),
                    Icon(
                      Icons.arrow_drop_down,
                      color: Colors.blueGrey[700],
                      size: isMobile ? 28 : 32,
                    ),
                  ],
                ),
              ),
            ),
          ),

          const Spacer(),
          ArticleManagementButtons(
            allowAdmin: true,
            allowClubDirectors: true,
            allowCorporateDirectors: true,
            newsSection: 'club',
            onViewMaintenanceRequests: () {
              showDialog(
                context: context,
                builder: (context) =>
                    const MaintenanceQueueDialog(), // coming next!
              );
            },
          ),
        ],
      ),
    );
  }
}
