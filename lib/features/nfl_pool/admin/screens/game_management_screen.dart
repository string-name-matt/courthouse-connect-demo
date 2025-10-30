import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../../models/nfl_pool/game_model.dart';
import '../../../../models/nfl_pool/week_model.dart';
import '../../../../utils/utils.dart';
import '../../providers/week_provider.dart';
import '../../providers/game_provider.dart';
import '../../services/nfl_pool_service.dart';

class GameManagementScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;

  const GameManagementScreen({
    super.key,
    required this.seasonId,
    required this.userId,
  });

  @override
  ConsumerState<GameManagementScreen> createState() => _GameManagementScreenState();
}

class _GameManagementScreenState extends ConsumerState<GameManagementScreen> {
  String? _selectedWeekId;
  bool _isDeleting = false;
  final Set<String> _deletingGames = {};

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
        title: const Text('Game Management'),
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
                  onPressed: () => ref.refresh(weeksBySeasonProvider(widget.seasonId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (weeks) => _buildContent(weeks, isTabletDevice),
        ),
      ),
    );
  }

  Widget _buildContent(List<Week> weeks, bool isTabletDevice) {
    if (weeks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.sports_football, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'No weeks found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Import the schedule first to create weeks and games',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    // Sort weeks by week number
    weeks.sort((a, b) => a.weekNumber.compareTo(b.weekNumber));

    // Set default selected week if none selected
    if (_selectedWeekId == null && weeks.isNotEmpty) {
      _selectedWeekId = weeks.first.id;
    }

    return Column(
      children: [
        _buildHeader(isTabletDevice),
        _buildWeekSelector(weeks, isTabletDevice),
        if (_selectedWeekId != null)
          Expanded(
            child: _buildGamesSection(_selectedWeekId!, isTabletDevice),
          ),
      ],
    );
  }

  Widget _buildHeader(bool isTabletDevice) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            warningOrange,
            warningOrange.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: warningOrange.withOpacity(0.3),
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
              Icons.sports_football,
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
                  'Game Management',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTabletDevice ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'View and manage individual games',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: isTabletDevice ? 14 : 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'DANGER',
              style: TextStyle(
                color: warningOrange,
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

  Widget _buildWeekSelector(List<Week> weeks, bool isTabletDevice) {
    return Container(
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 16),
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
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected ? primaryBlue : Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: isSelected ? primaryBlue : Colors.grey[300]!,
                ),
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: primaryBlue.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ] : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    week.displayName,
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  if (week.isActive)
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.white : successGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          )
              .animate(delay: (index * 100).ms)
              .fadeIn(duration: 400.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
        },
      ),
    );
  }

  Widget _buildGamesSection(String weekId, bool isTabletDevice) {
    final gamesAsync = ref.watch(gamesByWeekProvider(weekId));

    return gamesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error loading games: $error'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.refresh(gamesByWeekProvider(weekId)),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (games) => _buildGamesList(games, isTabletDevice),
    );
  }

  Widget _buildGamesList(List<Game> games, bool isTabletDevice) {
    if (games.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sports_football, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No games found for this week',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    // Sort games by game time
    games.sort((a, b) => a.gameTime.compareTo(b.gameTime));

    // Group games by matchup to identify duplicates
    final Map<String, List<Game>> gameGroups = {};
    for (final game in games) {
      final matchup = '${game.awayTeamAbbr} @ ${game.homeTeamAbbr}';
      gameGroups.putIfAbsent(matchup, () => []).add(game);
    }

    return Column(
      children: [
        if (gameGroups.values.any((group) => group.length > 1))
          _buildDuplicatesWarning(gameGroups),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: games.length,
            itemBuilder: (context, index) {
              final game = games[index];
              final matchup = '${game.awayTeamAbbr} @ ${game.homeTeamAbbr}';
              final isDuplicate = gameGroups[matchup]!.length > 1;
              
              return _buildGameCard(game, isDuplicate, isTabletDevice, index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDuplicatesWarning(Map<String, List<Game>> gameGroups) {
    final duplicateCount = gameGroups.values
        .where((group) => group.length > 1)
        .fold(0, (sum, group) => sum + group.length - 1);

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warningOrange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: warningOrange.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.warning, color: warningOrange, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Duplicate Games Detected',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Found $duplicateCount duplicate games. You can delete the extras below.',
                  style: TextStyle(color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameCard(Game game, bool isDuplicate, bool isTabletDevice, int index) {
    final isDeleting = _deletingGames.contains(game.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isDuplicate 
            ? Border.all(color: warningOrange, width: 2)
            : Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: isDuplicate 
                ? warningOrange.withOpacity(0.2)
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
                if (isDuplicate)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: warningOrange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'DUPLICATE',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: game.isCompleted ? successGreen : primaryBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    game.isCompleted ? 'COMPLETED' : 'SCHEDULED',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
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
                        '${game.awayTeam} @ ${game.homeTeam}',
                        style: TextStyle(
                          fontSize: isTabletDevice ? 20 : 18,
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        DateFormat('MMM d, y - h:mm a').format(game.gameTime),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                      if (game.isCompleted && game.homeScore != null && game.awayScore != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Final: ${game.awayTeamAbbr} ${game.awayScore} - ${game.homeScore} ${game.homeTeamAbbr}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: successGreen,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: isDeleting ? null : () => _confirmDeleteGame(game),
                  icon: isDeleting 
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete, size: 16),
                  label: Text(isDeleting ? 'Deleting...' : 'Delete'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: dangerRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
            
            if (game.isMondayNightGame || game.isThursdayNightGame) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryGold.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: primaryGold.withOpacity(0.5)),
                ),
                child: Text(
                  game.isMondayNightGame ? 'Monday Night Football' : 'Thursday Night Football',
                  style: const TextStyle(
                    color: primaryGold,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ).animate(delay: (index * 50).ms)
        .fadeIn(duration: 400.ms)
        .slideX(begin: 0.2, end: 0);
  }

  Future<void> _confirmDeleteGame(Game game) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Game'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Are you sure you want to delete this game?'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${game.awayTeam} @ ${game.homeTeam}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(DateFormat('MMM d, y - h:mm a').format(game.gameTime)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This will also delete any picks made for this game. This action cannot be undone.',
              style: TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: dangerRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteGame(game);
    }
  }

  Future<void> _deleteGame(Game game) async {
    setState(() {
      _deletingGames.add(game.id);
    });

    try {
      await NFLPoolService.deleteGame(game.id);
      
      // Refresh the games list
      if (_selectedWeekId != null) {
        ref.refresh(gamesByWeekProvider(_selectedWeekId!));
      }
      
      _showSuccess('Game deleted successfully');
    } catch (e) {
      _showError('Failed to delete game: $e');
    } finally {
      setState(() {
        _deletingGames.remove(game.id);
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
        title: const Text('Game Management'),
        content: const Text(
          'This screen allows you to view and delete individual games. '
          'Duplicate games are highlighted in orange. When you delete a game, '
          'any picks made for that game will also be deleted. Use with caution!',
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