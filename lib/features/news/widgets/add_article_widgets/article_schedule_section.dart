import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ArticleScheduleSection extends StatelessWidget {
  final String postType;
  final DateTime? startDateTime;
  final DateTime? endDateTime;
  final bool isPinned;
  final bool isClubDirector;
  final bool sendTestNotification;
  final bool sendNotification;
  final bool sendPushNotification;

  final void Function(String) onPostTypeChanged;
  final void Function() onPickStartDate;
  final void Function() onPickEndDate;
  final void Function(bool?) onPinnedChanged;
  final void Function(bool?) onSendTestChanged;
  final void Function(bool?) onSendChanged;
  final void Function(bool?) onSendPushChanged;

  const ArticleScheduleSection({
    super.key,
    required this.postType,
    required this.startDateTime,
    required this.endDateTime,
    required this.isPinned,
    required this.isClubDirector,
    required this.sendTestNotification,
    required this.sendNotification,
    required this.sendPushNotification,
    required this.onPostTypeChanged,
    required this.onPickStartDate,
    required this.onPickEndDate,
    required this.onPinnedChanged,
    required this.onSendTestChanged,
    required this.onSendChanged,
    required this.onSendPushChanged,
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
              'Scheduling & Options',
              style: GoogleFonts.roboto(
                fontSize: 18,
                color: Colors.blueGrey[800],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Post Type:',
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    color: Colors.blueGrey[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 12),
                DropdownButton<String>(
                  value: postType,
                  onChanged: (value) => onPostTypeChanged(value!),
                  items: ['Post Now', 'Schedule Post']
                      .map((type) => DropdownMenuItem(
                            value: type,
                            child: Text(type,
                                style: GoogleFonts.roboto(fontSize: 14)),
                          ))
                      .toList(),
                ),
              ],
            ),
            if (postType == 'Schedule Post') ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        startDateTime == null
                            ? 'Pick Start Date & Time'
                            : 'Start: ${startDateTime!.toLocal()}',
                        style: GoogleFonts.roboto(fontSize: 14),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: onPickStartDate,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        endDateTime == null
                            ? 'Pick End Date & Time'
                            : 'End: ${endDateTime!.toLocal()}',
                        style: GoogleFonts.roboto(fontSize: 14),
                      ),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: onPickEndDate,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Checkbox(value: isPinned, onChanged: onPinnedChanged),
                Text(
                  'Pin Article (Always show first for duration)',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    color: Colors.blueGrey[800],
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (!isClubDirector) ...[
              Row(
                children: [
                  Checkbox(
                      value: sendTestNotification,
                      onChanged: onSendTestChanged),
                  Text(
                    'Send test notification to myself',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: Colors.blueGrey[800],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Checkbox(value: sendNotification, onChanged: onSendChanged),
                  Text(
                    'Send in-app notification to employees',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: Colors.blueGrey[800],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Checkbox(
                      value: sendPushNotification,
                      onChanged: onSendPushChanged),
                  Text(
                    'Also send as push notification (optional)',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      color: Colors.blueGrey[800],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ]
          ],
        ),
      ),
    );
  }
}
