import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../models/nfl_pool/week_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/game_model.dart';
import '../providers/week_provider.dart';
import '../providers/pick_provider.dart';
import '../providers/game_provider.dart';

class MyPicksTab extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;
  final bool isTablet;
  final bool isMobile;

  const MyPicksTab({
    super.key,
    required this.seasonId,
    required this.userId,
    required this.isTablet,
    required this.isMobile,
  });

  @override
  ConsumerState<MyPicksTab> createState() => _MyPicksTabState();
}

class _MyPicksTabState extends ConsumerState<MyPicksTab> {
  String? _selectedWeekId;

  // NFL colors
  static const Color nflBlue = Color(0xFF013369);
  static const Color nflRed = Color(0xFFD50A0A);
  static const Color nflGreen = Color(0xFF00A651);
  static const Color nflGold = Color(0xFFFFB612);

  @override
  Widget build(BuildContext context) {
    final weeksAsync = ref.watch(weeksBySeasonProvider(widget.seasonId));

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: weeksAsync.when(
        loading: () => _buildLoadingWidget(),
        error: (error, stack) => _buildErrorWidget(error),
        data: (weeks) => _buildMyPicksContent(weeks),
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading your picks...'),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(dynamic error) {
    // Log error to console so Firebase index URLs are clickable
    print('My Picks Error: $error');
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          Text('Error: $error'),
        ],
      ),
    );
  }

  Widget _buildMyPicksContent(List<Week> weeks) {
    if (weeks.isEmpty) {
      return _buildEmptyState();
    }

    // Sort weeks by week number
    weeks.sort((a, b) => a.weekNumber.compareTo(b.weekNumber));
    
    // Set default selected week to current week or first week
    if (_selectedWeekId == null) {
      final currentWeek = weeks.firstWhere(
        (week) => week.isActive,
        orElse: () => weeks.first,
      );
      _selectedWeekId = currentWeek.id;
    }

    return Column(
      children: [
        _buildHeader(),
        _buildWeekSelector(weeks),
        Expanded(
          child: _buildPicksContent(_selectedWeekId!),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.how_to_vote,
            size: 64,
            color: Colors.grey[400],
          )
              .animate()
              .scale(duration: 800.ms, curve: Curves.elasticOut)
              .then()
              .shimmer(duration: 2000.ms),
          const SizedBox(height: 16),
          const Text(
            'No weeks available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          )
              .animate()
              .fadeIn(delay: 300.ms, duration: 600.ms),
          const SizedBox(height: 8),
          const Text(
            'Check back when the season starts!',
            style: TextStyle(color: Colors.grey),
          )
              .animate()
              .fadeIn(delay: 500.ms, duration: 600.ms),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(widget.isMobile ? 16 : 24),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [nflBlue, nflBlue.withOpacity(0.8)],
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.how_to_vote,
              color: Colors.white,
              size: 24,
            ),
          )
              .animate()
              .scale(duration: 600.ms, curve: Curves.elasticOut)
              .then()
              .shimmer(duration: 2000.ms, delay: 1000.ms),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'My Picks',
                  style: TextStyle(
                    fontSize: widget.isTablet ? 22 : 20,
                    fontWeight: FontWeight.bold,
                    color: nflBlue,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 600.ms)
                    .slideX(begin: -0.2, end: 0),
                Text(
                  'Track your picks throughout the season',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: widget.isTablet ? 14 : 12,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 400.ms, duration: 600.ms)
                    .slideX(begin: -0.2, end: 0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekSelector(List<Week> weeks) {
    return Container(
      height: 60,
      margin: EdgeInsets.symmetric(horizontal: widget.isMobile ? 16 : 24),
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
                color: isSelected ? nflBlue : Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: isSelected ? nflBlue : Colors.grey[300]!,
                ),
                boxShadow: isSelected ? [
                  BoxShadow(
                    color: nflBlue.withOpacity(0.3),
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
                        color: isSelected ? Colors.white : nflGreen,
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

  Widget _buildPicksContent(String weekId) {
    final userPicksAsync = ref.watch(userPicksProvider(UserWeekPicks(userId: widget.userId, weekId: weekId)));
    final gamesAsync = ref.watch(gamesByWeekProvider(weekId));

    return userPicksAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) {
        print('User Picks Error: $error');
        return Center(child: Text('Error loading picks: $error'));
      },
      data: (picks) {
        return gamesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) {
            print('Games Error: $error');
            return Center(child: Text('Error loading games: $error'));
          },
          data: (games) => _buildPicksList(picks, games),
        );
      },
    );
  }

  Widget _buildPicksList(List<Pick> picks, List<Game> games) {
    if (games.isEmpty) {
      return _buildNoGamesWidget();
    }

    // Create a map of game ID to pick
    final pickMap = {for (var pick in picks) pick.gameId: pick};
    
    // Calculate stats
    final totalGames = games.length;
    final totalPicks = picks.length;
    final correctPicks = picks.where((pick) => pick.isCorrect == true).length;
    final accuracy = totalPicks > 0 ? (correctPicks / totalPicks * 100) : 0.0;

    return Column(
      children: [
        _buildStatsCard(totalGames, totalPicks, correctPicks, accuracy),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.symmetric(
              horizontal: widget.isMobile ? 16 : 24,
              vertical: 16,
            ),
            itemCount: games.length,
            itemBuilder: (context, index) {
              final game = games[index];
              final pick = pickMap[game.id];
              
              return _buildPickCard(game, pick, index)
                  .animate(delay: (index * 100).ms)
                  .fadeIn(duration: 400.ms)
                  .slideX(begin: 0.2, end: 0);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNoGamesWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.sports_football,
            size: 48,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          const Text(
            'No games for this week',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(int totalGames, int totalPicks, int correctPicks, double accuracy) {
    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: widget.isMobile ? 16 : 24,
        vertical: 8,
      ),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [nflBlue.withOpacity(0.1), nflGold.withOpacity(0.1)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nflBlue.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('Games', totalGames.toString(), Icons.sports_football),
          _buildStatItem('Picks', totalPicks.toString(), Icons.how_to_vote),
          _buildStatItem('Correct', correctPicks.toString(), Icons.check_circle),
          _buildStatItem('Accuracy', '${accuracy.toStringAsFixed(1)}%', Icons.trending_up),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1));
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: nflBlue, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: nflBlue,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPickCard(Game game, Pick? pick, int index) {
    final hasPick = pick != null;
    final isCorrect = pick?.isCorrect == true;
    final isGameCompleted = game.isCompleted;

    Color borderColor;
    Color statusColor;
    IconData statusIcon;
    String statusText;

    if (!hasPick) {
      borderColor = Colors.grey[300]!;
      statusColor = Colors.grey[600]!;
      statusIcon = Icons.help_outline;
      statusText = 'No Pick';
    } else if (!isGameCompleted) {
      borderColor = nflBlue.withOpacity(0.3);
      statusColor = nflBlue;
      statusIcon = Icons.schedule;
      statusText = 'Pending';
    } else if (isCorrect) {
      borderColor = nflGreen.withOpacity(0.3);
      statusColor = nflGreen;
      statusIcon = Icons.check_circle;
      statusText = 'Correct';
    } else {
      borderColor = nflRed.withOpacity(0.3);
      statusColor = nflRed;
      statusIcon = Icons.cancel;
      statusText = 'Incorrect';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Status indicator
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isGameCompleted)
                  Text(
                    'FINAL',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            
            // Game matchup
            Text(
              '${game.awayTeam} @ ${game.homeTeam}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            
            // Game time or score
            if (isGameCompleted && game.homeScore != null && game.awayScore != null)
              Text(
                '${game.awayTeamAbbr} ${game.awayScore} - ${game.homeScore} ${game.homeTeamAbbr}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: nflGreen,
                ),
              )
            else
              Text(
                _formatGameTime(game.gameTime),
                style: TextStyle(color: Colors.grey[600]),
              ),
            
            if (hasPick) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'Your pick: ',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      pick.pickedTeam,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                    if (isGameCompleted) ...[
                      const SizedBox(width: 8),
                      Icon(
                        isCorrect ? Icons.check : Icons.close,
                        color: statusColor,
                        size: 16,
                      ),
                    ],
                  ],
                ),
              ),
            ] else ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.help_outline, color: Colors.grey[600], size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'No pick made',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatGameTime(DateTime gameTime) {
    final now = DateTime.now();
    final difference = gameTime.difference(now);
    
    if (difference.isNegative) {
      return 'Game started';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ${difference.inHours % 24}h';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ${difference.inMinutes % 60}m';
    } else {
      return '${difference.inMinutes}m';
    }
  }
}