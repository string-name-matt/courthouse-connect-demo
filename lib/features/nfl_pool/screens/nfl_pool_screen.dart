import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/app_user_provider.dart';
import '../../../utils/utils.dart';
import '../admin/screens/admin_dashboard_screen.dart';
import '../providers/season_provider.dart';
import '../utils/season_setup_helper.dart';
import '../widgets/current_week_tab.dart';
import '../widgets/leaderboard_tab.dart';
import '../widgets/my_picks_tab.dart';
import '../widgets/picks_overview_tab.dart';
import '../widgets/rules_tab.dart';

class NFLPoolScreen extends ConsumerStatefulWidget {
  const NFLPoolScreen({super.key});

  @override
  ConsumerState<NFLPoolScreen> createState() => _NFLPoolScreenState();
}

class _NFLPoolScreenState extends ConsumerState<NFLPoolScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  int _currentTabIndex = 0;

  // NFL-inspired colors
  static const Color nflBlue = Color(0xFF013369);
  static const Color nflRed = Color(0xFFD50A0A);
  static const Color nflSilver = Color(0xFFA5ACAF);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _tabController.addListener(() {
      if (_tabController.index != _currentTabIndex) {
        setState(() {
          _currentTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);
    final activeSeasonAsync = ref.watch(activeSeasonProvider);
    final isTabletDevice = isTablet(context);
    final isMobileDevice = isMobile(context);

    return Scaffold(
      body: activeSeasonAsync.when(
        loading: () => _buildLoadingState(),
        error: (error, stack) => _buildErrorState(error),
        data: (activeSeason) {
          if (activeSeason == null) {
            return _buildNoSeasonState();
          }

          return _buildMainContent(activeSeason.id, user?.user?.id ?? '',
              isTabletDevice, isMobileDevice);
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Container(
      decoration: _buildGradientBackground(),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(nflBlue),
              strokeWidth: 3,
            ),
            const SizedBox(height: 24),
            Text(
              'Loading NFL Pool...',
              style: TextStyle(
                color: nflBlue.withOpacity(0.8),
                fontSize: 18,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(dynamic error) {
    return Container(
      decoration: _buildGradientBackground(),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: nflRed),
            const SizedBox(height: 16),
            Text(
              'Oops! Something went wrong',
              style: TextStyle(
                color: nflBlue,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Error: $error',
              style: TextStyle(color: nflBlue.withOpacity(0.7)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => ref.refresh(activeSeasonProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: nflBlue,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoSeasonState() {
    final appUser = ref.watch(appUserProvider);
    final isAdmin = appUser.isAdmin;

    return Container(
      decoration: _buildGradientBackground(),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.sports_football,
              size: 80,
              color: nflBlue.withOpacity(0.6),
            )
                .animate()
                .scale(duration: 800.ms, curve: Curves.elasticOut)
                .then()
                .shimmer(duration: 2000.ms),
            const SizedBox(height: 24),
            Text(
              'No Active Season',
              style: TextStyle(
                color: nflBlue,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            )
                .animate()
                .fadeIn(delay: 300.ms, duration: 600.ms)
                .slideY(begin: 0.2, end: 0),
            const SizedBox(height: 8),
            Text(
              isAdmin
                  ? 'Create the first NFL season to get started!'
                  : 'Check back when the season starts!',
              style: TextStyle(
                color: nflBlue.withOpacity(0.7),
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(delay: 500.ms, duration: 600.ms)
                .slideY(begin: 0.2, end: 0),

            // Admin Setup Button
            if (isAdmin) ...[
              const SizedBox(height: 32),
              ElevatedButton.icon(
                onPressed: () => _setupInitialSeason(),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Create 2025 Season'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: nflBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              )
                  .animate()
                  .fadeIn(delay: 700.ms, duration: 600.ms)
                  .slideY(begin: 0.3, end: 0),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(String seasonId, String userId, bool isTabletDevice,
      bool isMobileDevice) {
    return Container(
      decoration: _buildGradientBackground(),
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(seasonId, userId, isTabletDevice, isMobileDevice),
            _buildTabBar(isTabletDevice),
            Expanded(
              child: _buildTabBarView(
                  seasonId, userId, isTabletDevice, isMobileDevice),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(String seasonId, String userId, bool isTabletDevice,
      bool isMobileDevice) {
    final user = ref.watch(appUserProvider);

    return Container(
      padding: EdgeInsets.all(isMobileDevice ? 12 : 24),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(isMobileDevice ? 8 : 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.sports_football,
                  color: nflBlue.withOpacity(0.8),
                  size: isMobileDevice ? 20 : 28,
                ),
              )
                  .animate()
                  .scale(duration: 600.ms, curve: Curves.elasticOut)
                  .then()
                  .shimmer(duration: 2000.ms, delay: 1000.ms),
              SizedBox(width: isMobileDevice ? 12 : 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '2025 Courthouse NFL Pool',
                      style: TextStyle(
                        color: nflBlue,
                        fontSize:
                            isMobileDevice ? 18 : (isTabletDevice ? 28 : 24),
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    )
                        .animate()
                        .fadeIn(delay: 200.ms, duration: 600.ms)
                        .slideX(begin: -0.2, end: 0),
                    if (user.user != null)
                      Text(
                        'Welcome back, ${user.user!.firstName}!',
                        style: TextStyle(
                          color: nflBlue.withOpacity(0.7),
                          fontSize:
                              isMobileDevice ? 12 : (isTabletDevice ? 16 : 14),
                          fontWeight: FontWeight.w500,
                        ),
                      )
                          .animate()
                          .fadeIn(delay: 400.ms, duration: 600.ms)
                          .slideX(begin: -0.2, end: 0),
                  ],
                ),
              ),
              Row(
                children: [
                  if (!isMobileDevice)
                    Container(
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.emoji_events,
                              color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Season 2025',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 600.ms, duration: 600.ms).scale(
                        begin: const Offset(0.8, 0.8), end: const Offset(1, 1)),
                  if (user?.isAdmin == true)
                    GestureDetector(
                      onTap: () => _navigateToAdminDashboard(seasonId, userId),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.admin_panel_settings,
                          color: nflBlue.withOpacity(0.8),
                          size: 20,
                        ),
                      ),
                    ).animate().fadeIn(delay: 800.ms, duration: 600.ms).scale(
                        begin: const Offset(0.8, 0.8), end: const Offset(1, 1)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(bool isTabletDevice) {
    final isMobileDevice = isMobile(context);
    return Container(
      margin: EdgeInsets.symmetric(
          horizontal: isMobileDevice ? 12 : (isTabletDevice ? 24 : 16)),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(23),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        indicatorPadding: const EdgeInsets.all(0),
        labelColor: nflBlue,
        unselectedLabelColor: nflBlue.withOpacity(0.6),
        labelStyle: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: isMobileDevice ? 10 : (isTabletDevice ? 14 : 12),
        ),
        unselectedLabelStyle: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: isMobileDevice ? 10 : (isTabletDevice ? 14 : 12),
        ),
        labelPadding: EdgeInsets.symmetric(
            horizontal: isMobileDevice ? 4 : 8, vertical: 4),
        tabs: [
          Padding(
            padding: EdgeInsets.all(isMobileDevice ? 4.0 : 8.0),
            child: const Tab(
              icon: Icon(Icons.calendar_today, size: 18),
              text: 'Current Week',
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobileDevice ? 4.0 : 8.0),
            child: const Tab(
              icon: Icon(Icons.grid_view, size: 18),
              text: 'Overview',
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobileDevice ? 4.0 : 8.0),
            child: const Tab(
              icon: Icon(Icons.leaderboard, size: 18),
              text: 'Leaderboard',
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobileDevice ? 4.0 : 8.0),
            child: const Tab(
              icon: Icon(Icons.how_to_vote, size: 18),
              text: 'My Picks',
            ),
          ),
          Padding(
            padding: EdgeInsets.all(isMobileDevice ? 4.0 : 8.0),
            child: const Tab(
              icon: Icon(Icons.rule, size: 18),
              text: 'Rules',
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: 400.ms, duration: 800.ms)
        .slideY(begin: -0.1, end: 0);
  }

  Widget _buildTabBarView(String seasonId, String userId, bool isTabletDevice,
      bool isMobileDevice) {
    return Container(
      margin: EdgeInsets.only(top: isMobileDevice ? 8 : 16),
      child: TabBarView(
        controller: _tabController,
        children: [
          CurrentWeekTab(
            seasonId: seasonId,
            userId: userId,
            isTablet: isTabletDevice,
            isMobile: isMobileDevice,
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .slideX(begin: _currentTabIndex == 0 ? 0.1 : -0.1, end: 0),
          PicksOverviewTab(
            seasonId: seasonId,
            isTablet: isTabletDevice,
            isMobile: isMobileDevice,
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .slideX(begin: _currentTabIndex == 3 ? 0.1 : -0.1, end: 0),
          LeaderboardTab(
            seasonId: seasonId,
            isTablet: isTabletDevice,
            isMobile: isMobileDevice,
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .slideX(begin: _currentTabIndex == 1 ? 0.1 : -0.1, end: 0),
          MyPicksTab(
            seasonId: seasonId,
            userId: userId,
            isTablet: isTabletDevice,
            isMobile: isMobileDevice,
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .slideX(begin: _currentTabIndex == 2 ? 0.1 : -0.1, end: 0),
          RulesTab(
            isTablet: isTabletDevice,
            isMobile: isMobileDevice,
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .slideX(begin: _currentTabIndex == 4 ? 0.1 : -0.1, end: 0),
        ],
      ),
    );
  }

  BoxDecoration _buildGradientBackground() {
    return const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFF8FAFC), // Very light blue-tinted white
          Color(0xFFE1EFFE), // Extremely light blue
          Color(0xFFD6EBFF), // Light blue-white
        ],
        stops: [0.0, 0.6, 1.0],
      ),
    );
  }

  Future<void> _setupInitialSeason() async {
    final appUser = ref.watch(appUserProvider);
    final user = appUser.user;

    if (user == null) {
      _showError('User data not available');
      return;
    }

    // Show loading dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Creating NFL Season...'),
          ],
        ),
      ),
    );

    try {
      await SeasonSetupHelper.completeInitialSetup(
        userId: user.id,
        displayName: '${user.firstName} ${user.lastName}',
        email: user.email,
      );

      // Close loading dialog
      Navigator.of(context).pop();

      // Refresh the season data
      ref.refresh(activeSeasonProvider);

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('🏈 NFL Season created successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      // Close loading dialog
      Navigator.of(context).pop();

      _showError('Failed to create season: $e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _navigateToAdminDashboard(String seasonId, String userId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => AdminDashboardScreen(
          seasonId: seasonId,
          userId: userId,
        ),
      ),
    );
  }
}
