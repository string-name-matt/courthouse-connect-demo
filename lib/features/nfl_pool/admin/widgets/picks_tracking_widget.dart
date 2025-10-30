import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/week_provider.dart';
import '../../services/picks_tracking_service.dart';

class PicksTrackingWidget extends ConsumerStatefulWidget {
  final String seasonId;
  final bool isTablet;

  const PicksTrackingWidget({
    super.key,
    required this.seasonId,
    required this.isTablet,
  });

  @override
  ConsumerState<PicksTrackingWidget> createState() =>
      _PicksTrackingWidgetState();
}

class _PicksTrackingWidgetState extends ConsumerState<PicksTrackingWidget> {
  String? _selectedWeekId;
  PickSubmissionStats? _currentStats;
  bool _isLoading = false;

  // Colors
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color successGreen = Color(0xFF10B981);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color lightGray = Color(0xFFF3F4F6);

  @override
  Widget build(BuildContext context) {
    final weeksAsync = ref.watch(weeksBySeasonProvider(widget.seasonId));

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(),
          weeksAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('Error: $error'),
              ),
            ),
            data: (weeks) => _buildContent(weeks),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryBlue, primaryBlue.withOpacity(0.8)],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.analytics,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Picks Tracking',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.isTablet ? 20 : 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Monitor participant pick submissions',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: widget.isTablet ? 14 : 12,
                  ),
                ),
              ],
            ),
          ),
          if (_currentStats != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '${_currentStats!.participantsWithPicks}/${_currentStats!.totalParticipants}',
                style: const TextStyle(
                  color: primaryBlue,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms);
  }

  Widget _buildContent(List<dynamic> weeks) {
    if (weeks.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(Icons.sports_football, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'No weeks available',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    // Set default week
    if (_selectedWeekId == null && weeks.isNotEmpty) {
      _selectedWeekId = weeks.first.id;
      _loadPickStats();
    }

    return Column(
      children: [
        _buildWeekSelector(weeks),
        if (_isLoading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: CircularProgressIndicator(),
          )
        else if (_currentStats != null)
          _buildStatsDisplay(),
      ],
    );
  }

  Widget _buildWeekSelector(List<dynamic> weeks) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: weeks.length,
        itemBuilder: (context, index) {
          final week = weeks[index];
          final isSelected = week.id == _selectedWeekId;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedWeekId = week.id;
              });
              _loadPickStats();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? primaryBlue : Colors.grey[100],
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? primaryBlue : Colors.grey[300]!,
                ),
              ),
              child: Center(
                child: Text(
                  week.displayName,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatsDisplay() {
    final stats = _currentStats!;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Overall stats cards
          Row(
            children: [
              Expanded(
                  child: _buildStatCard(
                'Total Participants',
                stats.totalParticipants.toString(),
                Icons.people,
                primaryBlue,
              )),
              const SizedBox(width: 12),
              Expanded(
                  child: _buildStatCard(
                'With Picks',
                stats.participantsWithPicks.toString(),
                Icons.check_circle,
                successGreen,
              )),
              const SizedBox(width: 12),
              Expanded(
                  child: _buildStatCard(
                'Missing Picks',
                stats.participantsWithoutPicks.toString(),
                Icons.warning,
                dangerRed,
              )),
            ],
          ),
          const SizedBox(height: 16),

          // Participation rate
          _buildParticipationRate(stats),

          const SizedBox(height: 20),

          // Action buttons
          _buildActionButtons(stats),

          const SizedBox(height: 20),

          // Participants list
          _buildParticipantsList(stats),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.8, 0.8));
  }

  Widget _buildParticipationRate(PickSubmissionStats stats) {
    final rate = stats.participationRate;
    final percentage = (rate * 100).round();

    Color rateColor;
    if (percentage >= 80) {
      rateColor = successGreen;
    } else if (percentage >= 50) {
      rateColor = warningOrange;
    } else {
      rateColor = dangerRed;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: rateColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: rateColor.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Participation Rate',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
              Text(
                '$percentage%',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: rateColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: rate,
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation<Color>(rateColor),
            minHeight: 6,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms, duration: 400.ms);
  }

  Widget _buildActionButtons(PickSubmissionStats stats) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: stats.participantsWithoutPicks > 0
                ? () => _showReminderDialog()
                : null,
            icon: const Icon(Icons.email, size: 16),
            label: Text('Send Reminders (${stats.participantsWithoutPicks})'),
            style: ElevatedButton.styleFrom(
              backgroundColor: warningOrange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _refreshStats(),
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantsList(PickSubmissionStats stats) {
    final sortedParticipants =
        List<ParticipantPickStatus>.from(stats.participantDetails)
          ..sort((a, b) {
            // Sort by completion status, then by name
            if (a.isComplete != b.isComplete) {
              return a.isComplete ? 1 : -1; // Incomplete first
            }
            return a.displayName.compareTo(b.displayName);
          });

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[200]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: const Row(
              children: [
                Expanded(
                    child: Text('Participant',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                SizedBox(
                    width: 80,
                    child: Text('Picks',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                SizedBox(
                    width: 60,
                    child: Text('Status',
                        style: TextStyle(fontWeight: FontWeight.bold))),
              ],
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sortedParticipants.length,
            itemBuilder: (context, index) {
              final participant = sortedParticipants[index];
              return _buildParticipantRow(participant, index);
            },
          ),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms, duration: 600.ms);
  }

  Widget _buildParticipantRow(ParticipantPickStatus participant, int index) {
    Color statusColor;
    IconData statusIcon;
    String statusText;

    if (participant.isComplete) {
      statusColor = successGreen;
      statusIcon = Icons.check_circle;
      statusText = 'Complete';
    } else if (participant.hasSubmittedPicks) {
      statusColor = warningOrange;
      statusIcon = Icons.star_half;
      statusText = 'Partial';
    } else {
      statusColor = dangerRed;
      statusIcon = Icons.cancel;
      statusText = 'Missing';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey[100]!),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participant.displayName,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                if (participant.lastPickSubmission != null)
                  Text(
                    'Last pick: ${_formatDateTime(participant.lastPickSubmission!)}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 80,
            child: Text(
              '${participant.picksSubmitted}/${participant.expectedPicks}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(
            width: 60,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusIcon, color: statusColor, size: 16),
                const SizedBox(width: 4),
                Text(
                  statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate(delay: (index * 50).ms).fadeIn(duration: 300.ms);
  }

  void _loadPickStats() async {
    if (_selectedWeekId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final stats =
          await PicksTrackingService.getWeekPickStats(_selectedWeekId!);
      setState(() {
        _currentStats = stats;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading pick stats: $e')),
        );
      }
    }
  }

  void _refreshStats() {
    _loadPickStats();
  }

  void _showReminderDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send Pick Reminders'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
                'Send reminders to ${_currentStats!.participantsWithoutPicks} participants who haven\'t submitted picks?'),
            const SizedBox(height: 16),
            const Text(
              'This feature requires Mailgun integration to be configured.',
              style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _sendReminders();
            },
            style: ElevatedButton.styleFrom(backgroundColor: warningOrange),
            child: const Text('Send Reminders'),
          ),
        ],
      ),
    );
  }

  void _sendReminders() {
    // TODO: Implement reminder sending with Mailgun
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
            'Reminder functionality will be available once Mailgun is configured'),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}
