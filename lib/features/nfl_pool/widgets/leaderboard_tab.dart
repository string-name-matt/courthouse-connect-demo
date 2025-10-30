import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import '../providers/participant_provider.dart';
import '../services/nfl_pool_service.dart';
import '../services/scoring_service.dart';

class LeaderboardTab extends ConsumerStatefulWidget {
  final String seasonId;
  final bool isTablet;
  final bool isMobile;

  const LeaderboardTab({
    super.key,
    required this.seasonId,
    required this.isTablet,
    required this.isMobile,
  });

  @override
  ConsumerState<LeaderboardTab> createState() => _LeaderboardTabState();
}

class _LeaderboardTabState extends ConsumerState<LeaderboardTab> {
  // NFL colors
  static const Color nflBlue = Color(0xFF013369);
  static const Color nflRed = Color(0xFFD50A0A);
  static const Color nflGold = Color(0xFFFFB612);
  static const Color nflSilver = Color(0xFFA5ACAF);

  @override
  void initState() {
    super.initState();

    // Set up callback to refresh leaderboard when scores are updated
    ScoringService.onScoresUpdated = (seasonId) {
      if (mounted && seasonId == widget.seasonId) {
        refreshLeaderboard(ref, seasonId);
      }
    };
  }

  @override
  void dispose() {
    // Clean up callback
    if (ScoringService.onScoresUpdated != null) {
      ScoringService.onScoresUpdated = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final leaderboardAsync = ref.watch(leaderboardProvider(widget.seasonId));

    // Add manual refresh on pull down
    return RefreshIndicator(
      onRefresh: () async {
        refreshLeaderboard(ref, widget.seasonId);
      },
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: leaderboardAsync.when(
          loading: () => _buildLoadingWidget(),
          error: (error, stack) => _buildErrorWidget(error),
          data: (participants) => _buildLeaderboard(participants),
        ),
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
          Text('Loading leaderboard...'),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(dynamic error) {
    // Log error to console so Firebase index URLs are clickable
    print('Leaderboard Error: $error');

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

  Widget _buildLeaderboard(List<PoolParticipant> participants) {
    if (participants.isEmpty) {
      return _buildEmptyLeaderboard();
    }

    // Sort participants by total score
    participants.sort((a, b) => b.totalScore.compareTo(a.totalScore));

    return Column(
      children: [
        _buildHeader(participants.length),
        if (participants.isNotEmpty) _buildTopThree(participants),
        Expanded(
          child: _buildParticipantsList(participants),
        ),
      ],
    );
  }

  Widget _buildEmptyLeaderboard() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.leaderboard,
            size: 64,
            color: Colors.grey[400],
          )
              .animate()
              .scale(duration: 800.ms, curve: Curves.elasticOut)
              .then()
              .shimmer(duration: 2000.ms),
          const SizedBox(height: 16),
          const Text(
            'No participants yet',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ).animate().fadeIn(delay: 300.ms, duration: 600.ms),
          const SizedBox(height: 8),
          const Text(
            'Be the first to join the pool!',
            style: TextStyle(color: Colors.grey),
          ).animate().fadeIn(delay: 500.ms, duration: 600.ms),
        ],
      ),
    );
  }

  Widget _buildHeader(int participantCount) {
    return Container(
      padding: EdgeInsets.all(widget.isMobile ? 12 : 24),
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
              Icons.emoji_events,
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
                  'Leaderboard',
                  style: TextStyle(
                    fontSize:
                        widget.isMobile ? 18 : (widget.isTablet ? 22 : 20),
                    fontWeight: FontWeight.bold,
                    color: nflBlue,
                  ),
                )
                    .animate()
                    .fadeIn(delay: 200.ms, duration: 600.ms)
                    .slideX(begin: -0.2, end: 0),
                Text(
                  '$participantCount participant${participantCount == 1 ? '' : 's'}',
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: nflGold,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Text(
              'Season 2025',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          )
              .animate()
              .fadeIn(delay: 600.ms, duration: 600.ms)
              .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1)),
        ],
      ),
    );
  }

  Widget _buildTopThree(List<PoolParticipant> participants) {
    final topThree = participants.take(3).toList();

    return Container(
      margin: EdgeInsets.symmetric(horizontal: widget.isMobile ? 12 : 24),
      padding: EdgeInsets.all(widget.isMobile ? 12 : 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            nflBlue.withOpacity(0.1),
            nflGold.withOpacity(0.1),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nflGold.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Text(
            '🏆 Top Performers',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: widget.isMobile ? 12 : 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              if (topThree.length > 1)
                _buildPodiumSpot(topThree[1], 2, nflSilver),
              if (topThree.isNotEmpty)
                _buildPodiumSpot(topThree[0], 1, nflGold),
              if (topThree.length > 2)
                _buildPodiumSpot(topThree[2], 3, const Color(0xFFCD7F32)),
            ],
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: 300.ms, duration: 800.ms)
        .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1));
  }

  Widget _buildPodiumSpot(
      PoolParticipant participant, int position, Color color) {
    final isFirst = position == 1;

    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(isFirst ? 16 : 12),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            position.toString(),
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: isFirst ? 20 : 16,
            ),
          ),
        )
            .animate(delay: (position * 200).ms)
            .scale(duration: 600.ms, curve: Curves.elasticOut)
            .then()
            .shimmer(duration: 1500.ms),
        const SizedBox(height: 8),
        SizedBox(
          width: 80,
          child: Text(
            participant.displayName,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: isFirst ? 14 : 12,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          '${participant.totalScore} pts',
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: isFirst ? 14 : 12,
          ),
        ),
      ],
    );
  }

  Widget _buildParticipantsList(List<PoolParticipant> participants) {
    return ListView.builder(
      padding: EdgeInsets.symmetric(
        horizontal: widget.isMobile ? 12 : 24,
        vertical: widget.isMobile ? 8 : 16,
      ),
      itemCount: participants.length,
      itemBuilder: (context, index) {
        final participant = participants[index];
        final rank = index + 1;

        return _buildParticipantCard(participant, rank, index)
            .animate(delay: (index * 50).ms)
            .fadeIn(duration: 400.ms)
            .slideX(begin: 0.2, end: 0);
      },
    );
  }

  Widget _buildParticipantCard(
      PoolParticipant participant, int rank, int index) {
    Color rankColor;
    IconData rankIcon;

    switch (rank) {
      case 1:
        rankColor = nflGold;
        rankIcon = Icons.emoji_events;
        break;
      case 2:
        rankColor = nflSilver;
        rankIcon = Icons.military_tech;
        break;
      case 3:
        rankColor = const Color(0xFFCD7F32);
        rankIcon = Icons.workspace_premium;
        break;
      default:
        rankColor = Colors.grey[600]!;
        rankIcon = Icons.person;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: rank <= 3
            ? Border.all(
                color: rankColor.withOpacity(0.3),
                width: 2,
              )
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Rank indicator
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: rankColor,
                shape: BoxShape.circle,
              ),
              child: rank <= 3
                  ? Icon(rankIcon, color: Colors.white, size: 20)
                  : Center(
                      child: Text(
                        rank.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 16),

            // Participant info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    participant.displayName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: widget.isTablet ? 16 : 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  FutureBuilder<String>(
                    future: _getOverallRecord(participant),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return Row(
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Loading record...',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        );
                      }

                      final record = snapshot.data ?? '0-0';
                      return Row(
                        children: [
                          Icon(Icons.sports_football,
                              size: 12, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text(
                            'Overall Record: $record',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),

            // Stats
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${participant.totalScore}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: widget.isTablet ? 20 : 18,
                    color: nflBlue,
                  ),
                ),
                const Text(
                  'points',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),

            // Weekly wins badge
            if (participant.weeklyWins > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: nflGold.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.stars, size: 12, color: nflGold),
                    const SizedBox(width: 4),
                    Text(
                      '${participant.weeklyWins}W',
                      style: const TextStyle(
                        color: nflGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<String> _getOverallRecord(PoolParticipant participant) async {
    try {
      // Get all picks for this participant across all weeks
      final picks = await NFLPoolService.getPicksByUser(
          participant.userId, widget.seasonId);
      debugPrint('📊 RECORD DEBUG for ${participant.displayName}:');
      debugPrint('  Total picks: ${picks.length}');

      if (picks.isEmpty) {
        debugPrint('  No picks found - returning 0-0');
        return '0-0';
      }

      // Group picks by game to handle multiple picks per game
      final Map<String, Pick> gameResults = {};

      // For each game, keep only the most recent pick (latest submission)
      for (final pick in picks) {
        final existingPick = gameResults[pick.gameId];
        if (existingPick == null ||
            pick.submittedAt.isAfter(existingPick.submittedAt)) {
          gameResults[pick.gameId] = pick;
        }
      }

      // Count wins and losses from unique games only
      int wins = 0;
      int losses = 0;
      int unscored = 0;

      debugPrint('  Unique games played: ${gameResults.length}');

      for (final gameResult in gameResults.values) {
        debugPrint(
            '  Game ${gameResult.gameId}: ${gameResult.pickedTeam} - isCorrect: ${gameResult.isCorrect}');

        // Only count picks that have been scored (game completed and result determined)
        if (gameResult.isCorrect != null) {
          if (gameResult.isCorrect == true) {
            wins++;
            debugPrint('    ✅ WIN');
          } else {
            losses++;
            debugPrint('    ❌ LOSS');
          }
        } else {
          unscored++;
          debugPrint('    ⏳ NOT SCORED YET');
        }
      }

      debugPrint('  Final record: $wins-$losses (${unscored} unscored)');
      return '$wins-$losses';
    } catch (e) {
      debugPrint(
          'Error calculating overall record for ${participant.displayName}: $e');
      return '0-0';
    }
  }
}
