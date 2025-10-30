import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../utils/utils.dart';
import 'export_records_screen.dart';
import 'game_management_screen.dart';
import 'game_schedule_import_screen.dart';
import 'participant_management_screen.dart';
import 'payment_tracking_screen.dart';
import 'payout_calculator_screen.dart';
import 'score_override_screen.dart';
import 'season_setup_wizard_screen.dart';
import 'week_management_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;

  const AdminDashboardScreen({
    super.key,
    required this.seasonId,
    required this.userId,
  });

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _gridAnimationController;

  // Premium colors
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color darkGray = Color(0xFF1F2937);
  static const Color lightGray = Color(0xFFF3F4F6);

  @override
  void initState() {
    super.initState();
    _gridAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _gridAnimationController.forward();
  }

  @override
  void dispose() {
    _gridAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTabletDevice = isTablet(context);
    final isMobileDevice = isMobile(context);

    return Scaffold(
      backgroundColor: lightGray,
      appBar: _buildAppBar(isTabletDevice),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobileDevice ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isTabletDevice),
              const SizedBox(height: 24),
              _buildQuickStats(isTabletDevice),
              const SizedBox(height: 32),
              _buildAdminTools(isTabletDevice, isMobileDevice),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(bool isTabletDevice) {
    return AppBar(
      backgroundColor: primaryBlue,
      foregroundColor: Colors.white,
      title: Text(
        'NFL Pool Admin',
        style: TextStyle(
          fontSize: isTabletDevice ? 20 : 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      actions: [
        IconButton(
          onPressed: () => _showAdminInfo(),
          icon: const Icon(Icons.info_outline),
        ),
      ],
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
              color: primaryGold.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.admin_panel_settings,
              color: primaryGold,
              size: isTabletDevice ? 32 : 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Administrator Dashboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTabletDevice ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manage your NFL pool with powerful admin tools',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: isTabletDevice ? 14 : 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: primaryGold,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'ADMIN',
              style: TextStyle(
                color: primaryBlue,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.2, end: 0);
  }

  Widget _buildQuickStats(bool isTabletDevice) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Active Players',
            '24',
            Icons.people,
            successGreen,
            isTabletDevice,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Total Paid',
            '\$1,200',
            Icons.attach_money,
            primaryGold,
            isTabletDevice,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildStatCard(
            'Weeks Left',
            '12',
            Icons.calendar_today,
            primaryBlue,
            isTabletDevice,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color,
      bool isTabletDevice) {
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
        children: [
          Icon(icon, color: color, size: isTabletDevice ? 32 : 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: isTabletDevice ? 24 : 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    )
        .animate(delay: 200.ms)
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
  }

  Widget _buildAdminTools(bool isTabletDevice, bool isMobileDevice) {
    final tools = [
      AdminTool(
        title: 'Game Schedule Import',
        subtitle: 'Auto-import NFL matchups from ESPN',
        icon: Icons.download,
        color: successGreen,
        onTap: () => _navigateToGameImport(),
      ),
      AdminTool(
        title: 'Week Management',
        subtitle: 'Activate weeks and manage settings',
        icon: Icons.calendar_today,
        color: primaryBlue,
        onTap: () => _navigateToWeekManagement(),
      ),
      AdminTool(
        title: 'Game Management',
        subtitle: 'View and delete individual games',
        icon: Icons.sports_football,
        color: warningOrange,
        onTap: () => _navigateToGameManagement(),
        isHighlighted: true,
      ),
      AdminTool(
        title: 'Participant Management',
        subtitle: 'Add, remove, and manage players',
        icon: Icons.people_outline,
        color: primaryBlue,
        onTap: () => _navigateToParticipantManagement(),
      ),
      AdminTool(
        title: 'Payment Tracking',
        subtitle: 'Track who has paid entry fees',
        icon: Icons.payment,
        color: primaryGold,
        onTap: () => _navigateToPaymentTracking(),
      ),
      AdminTool(
        title: 'Score Override',
        subtitle: 'Manually adjust game results',
        icon: Icons.edit_note,
        color: warningOrange,
        onTap: () => _navigateToScoreOverride(),
      ),
      AdminTool(
        title: 'Season Setup',
        subtitle: 'Create new season and weeks',
        icon: Icons.settings,
        color: darkGray,
        onTap: () => _navigateToSeasonSetup(),
      ),
      AdminTool(
        title: 'Payout Calculator',
        subtitle: 'Calculate prize distributions',
        icon: Icons.calculate,
        color: successGreen,
        onTap: () => _navigateToPayoutCalculator(),
      ),
      AdminTool(
        title: 'Export Records',
        subtitle: 'Download data for analysis',
        icon: Icons.file_download,
        color: primaryBlue,
        onTap: () => _navigateToExportRecords(),
      ),
    ];

    return AnimatedBuilder(
      animation: _gridAnimationController,
      builder: (context, child) {
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: isMobileDevice
                ? 1
                : isTabletDevice
                    ? 3
                    : 2,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: isMobileDevice ? 3.5 : 2.5,
          ),
          itemCount: tools.length,
          itemBuilder: (context, index) {
            final tool = tools[index];
            final delay = index * 100;

            return _buildAdminToolCard(tool, isTabletDevice, delay);
          },
        );
      },
    );
  }

  Widget _buildAdminToolCard(AdminTool tool, bool isTabletDevice, int delay) {
    return GestureDetector(
      onTap: () async {
        await HapticFeedback.mediumImpact();
        tool.onTap();
      },
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: tool.isHighlighted
              ? Border.all(color: tool.color.withOpacity(0.3), width: 2)
              : null,
          boxShadow: [
            BoxShadow(
              color: tool.isHighlighted
                  ? tool.color.withOpacity(0.1)
                  : Colors.black.withOpacity(0.05),
              blurRadius: tool.isHighlighted ? 12 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: tool.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    tool.icon,
                    color: tool.color,
                    size: isTabletDevice ? 28 : 24,
                  ),
                ),
                const Spacer(),
                if (tool.isHighlighted)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: tool.color,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'NEW',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              tool.title,
              style: TextStyle(
                fontSize: isTabletDevice ? 16 : 14,
                fontWeight: FontWeight.bold,
                color: darkGray,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tool.subtitle,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    )
        .animate(delay: delay.ms)
        .fadeIn(duration: 600.ms)
        .slideY(begin: 0.2, end: 0)
        .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1));
  }

  void _navigateToGameImport() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GameScheduleImportScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToWeekManagement() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => WeekManagementScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToGameManagement() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => GameManagementScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToParticipantManagement() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ParticipantManagementScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToPaymentTracking() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PaymentTrackingScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToScoreOverride() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ScoreOverrideScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToSeasonSetup() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => SeasonSetupWizardScreen(
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToPayoutCalculator() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => PayoutCalculatorScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _navigateToExportRecords() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ExportRecordsScreen(
          seasonId: widget.seasonId,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _showAdminInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Admin Dashboard'),
        content: const Text(
          'This dashboard provides tools to manage your NFL pool. '
          'Use the Game Schedule Import to automatically set up matchups from ESPN, '
          'manage participants, track payments, and handle all pool administration.',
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
}

class AdminTool {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool isHighlighted;

  AdminTool({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isHighlighted = false,
  });
}
