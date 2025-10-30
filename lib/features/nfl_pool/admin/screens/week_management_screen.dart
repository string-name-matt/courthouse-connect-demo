import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../models/nfl_pool/week_model.dart';
import '../../../../utils/utils.dart';
import '../../providers/week_provider.dart';
import '../../services/nfl_email_service.dart';
import '../../services/nfl_pool_service.dart';

class WeekManagementScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;

  const WeekManagementScreen({
    super.key,
    required this.seasonId,
    required this.userId,
  });

  @override
  ConsumerState<WeekManagementScreen> createState() =>
      _WeekManagementScreenState();
}

class _WeekManagementScreenState extends ConsumerState<WeekManagementScreen> {
  bool _isUpdating = false;

  // Premium colors
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color lightGray = Color(0xFFF3F4F6);

  @override
  Widget build(BuildContext context) {
    final isTabletDevice = isTablet(context);
    final weeksAsync = ref.watch(weeksBySeasonProvider(widget.seasonId));

    return Scaffold(
      backgroundColor: lightGray,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        title: const Text('Week Management'),
        actions: [
          IconButton(
            onPressed: () => _showHelp(),
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: weeksAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 64, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error loading weeks: $error'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () =>
                      ref.refresh(weeksBySeasonProvider(widget.seasonId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (weeks) => _buildWeeksList(weeks, isTabletDevice),
        ),
      ),
    );
  }

  Widget _buildWeeksList(List<Week> weeks, bool isTabletDevice) {
    if (weeks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No weeks found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              'Import the schedule first to create weeks',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    // Sort weeks by week number
    weeks.sort((a, b) => a.weekNumber.compareTo(b.weekNumber));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(isTabletDevice),
          const SizedBox(height: 24),
          _buildQuickActions(weeks, isTabletDevice),
          const SizedBox(height: 24),
          ...weeks.map((week) => _buildWeekCard(week, isTabletDevice)),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isTabletDevice) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryBlue,
            primaryBlue.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.calendar_today,
              color: Colors.white,
              size: isTabletDevice ? 32 : 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Week Management',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTabletDevice ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage week activation and settings',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: isTabletDevice ? 14 : 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.2, end: 0);
  }

  Widget _buildQuickActions(List<Week> weeks, bool isTabletDevice) {
    final hasActiveWeek = weeks.any((w) => w.isActive);
    final week1 = weeks.where((w) => w.weekNumber == 1).firstOrNull;

    return Container(
      padding: const EdgeInsets.all(20),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: isTabletDevice ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          if (!hasActiveWeek && week1 != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: successGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: successGreen.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.info, color: successGreen, size: 20),
                      const SizedBox(width: 8),
                      const Text(
                        'No Active Week',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No week is currently active. Users can\'t see games or make picks until you activate a week.',
                    style: TextStyle(color: Colors.black87),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _isUpdating ? null : () => _activateWeek(week1),
                    icon: _isUpdating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.play_arrow),
                    label:
                        Text(_isUpdating ? 'Activating...' : 'Activate Week 1'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: successGreen,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
          // Test Email Button for Active Week
          if (hasActiveWeek) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: warningOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: warningOrange.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.email, color: warningOrange, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Test New Week Email',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Send a test email for the currently active week. Choose to send only to yourself for testing.',
                    style: TextStyle(color: Colors.black87, fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: _isUpdating
                            ? null
                            : () => _sendTestEmail(testOnly: true),
                        icon: _isUpdating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.send, size: 16),
                        label: Text(_isUpdating
                            ? 'Sending...'
                            : 'Send to My Email Only'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: warningOrange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      OutlinedButton.icon(
                        onPressed: _isUpdating
                            ? null
                            : () => _sendTestEmail(testOnly: false),
                        icon: const Icon(Icons.groups, size: 16),
                        label: const Text('Send to All Participants'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: warningOrange,
                          side: const BorderSide(color: warningOrange),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeekCard(Week week, bool isTabletDevice) {
    final isActive = week.isActive;
    final now = DateTime.now();
    final isPickDeadlinePassed = now.isAfter(week.pickDeadline);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isActive ? Border.all(color: successGreen, width: 2) : null,
        boxShadow: [
          BoxShadow(
            color: isActive
                ? successGreen.withOpacity(0.2)
                : Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: isActive ? successGreen : Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive ? Icons.play_arrow : Icons.pause,
                        color: isActive ? Colors.white : Colors.grey[600],
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isActive ? 'ACTIVE' : 'INACTIVE',
                        style: TextStyle(
                          color: isActive ? Colors.white : Colors.grey[600],
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (!isActive)
                  ElevatedButton.icon(
                    onPressed: _isUpdating ? null : () => _activateWeek(week),
                    icon: const Icon(Icons.play_arrow, size: 16),
                    label: const Text('Activate'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryBlue,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        week.displayName,
                        style: TextStyle(
                          fontSize: isTabletDevice ? 20 : 18,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${DateFormat('MMM d').format(week.startDate)} - ${DateFormat('MMM d').format(week.endDate)}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Week ${week.weekNumber}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      week.weekType.name.toUpperCase(),
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isPickDeadlinePassed
                    ? dangerRed.withOpacity(0.1)
                    : warningOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isPickDeadlinePassed
                      ? dangerRed.withOpacity(0.3)
                      : warningOrange.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPickDeadlinePassed ? Icons.lock : Icons.schedule,
                    color: isPickDeadlinePassed ? dangerRed : warningOrange,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isPickDeadlinePassed
                              ? 'Pick Deadline Passed'
                              : 'Pick Deadline',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isPickDeadlinePassed
                                ? dangerRed
                                : warningOrange,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          DateFormat('MMM d, h:mm a').format(week.pickDeadline),
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    )
        .animate(delay: (week.weekNumber * 50).ms)
        .fadeIn(duration: 400.ms)
        .slideX(begin: 0.2, end: 0);
  }

  Future<void> _activateWeek(Week week) async {
    setState(() {
      _isUpdating = true;
    });

    try {
      await NFLPoolService.activateWeek(widget.seasonId, week.id);

      // Refresh the weeks list
      ref.refresh(weeksBySeasonProvider(widget.seasonId));

      _showSuccess('${week.displayName} is now active!');
    } catch (e) {
      _showError('Failed to activate week: $e');
    } finally {
      setState(() {
        _isUpdating = false;
      });
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Text(message),
          ],
        ),
        backgroundColor: successGreen,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: dangerRed,
      ),
    );
  }

  void _showHelp() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Week Management'),
        content: const Text(
          'Activate weeks to make them available to users. Only one week can be active at a time. '
          'When a week is active, users can see the games and make their picks until the pick deadline.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendTestEmail({required bool testOnly}) async {
    setState(() {
      _isUpdating = true;
    });

    try {
      // Get the active week
      final weeksAsync = ref.read(weeksBySeasonProvider(widget.seasonId));
      final weeks = weeksAsync.value ?? [];
      final activeWeek = weeks.where((w) => w.isActive).firstOrNull;

      if (activeWeek == null) {
        _showError('No active week found');
        return;
      }

      if (testOnly) {
        // Send only to the current user's email
        // TODO: Replace with actual admin email lookup
        const testEmail =
            'matt.smith@courthousefit.com'; // CHANGE THIS TO YOUR EMAIL

        await NFLEmailService.sendNewWeekNotification(
          seasonId: widget.seasonId,
          week: activeWeek,
          testEmail: testEmail, // This parameter needs to be added
        );

        _showSuccess('Test email sent to $testEmail!');
      } else {
        // Send to all participants
        await NFLEmailService.sendNewWeekNotification(
          seasonId: widget.seasonId,
          week: activeWeek,
        );

        _showSuccess('Emails sent to all participants!');
      }
    } catch (e) {
      _showError('Failed to send email: $e');
    } finally {
      setState(() {
        _isUpdating = false;
      });
    }
  }
}
