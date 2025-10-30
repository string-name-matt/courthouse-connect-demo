import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import '../providers/game_provider.dart';
import '../providers/participant_provider.dart';
import '../providers/pick_provider.dart';
import '../providers/week_provider.dart';
import '../services/nfl_pool_service.dart';
import '../services/team_logo_service.dart';

class CurrentWeekTab extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;
  final bool isTablet;
  final bool isMobile;

  const CurrentWeekTab({
    super.key,
    required this.seasonId,
    required this.userId,
    required this.isTablet,
    required this.isMobile,
  });

  @override
  ConsumerState<CurrentWeekTab> createState() => _CurrentWeekTabState();
}

class _CurrentWeekTabState extends ConsumerState<CurrentWeekTab> {
  Map<String, String> _selectedPicks = {};
  bool _isSubmitting = false;

  // NFL colors
  static const Color nflBlue = Color(0xFF013369);
  static const Color nflRed = Color(0xFFD50A0A);
  static const Color nflGreen = Color(0xFF00A651);

  @override
  Widget build(BuildContext context) {
    final currentWeekAsync = ref.watch(currentWeekProvider(widget.seasonId));

    return currentWeekAsync.when(
      loading: () => _buildLoadingWidget(),
      error: (error, stack) => _buildErrorWidget(error),
      data: (currentWeek) {
        if (currentWeek == null) {
          return _buildNoWeekWidget();
        }

        return _buildWeekContent(currentWeek.id);
      },
    );
  }

  Widget _buildLoadingWidget() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading games...'),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget(dynamic error) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            Text('Error: $error'),
          ],
        ),
      ),
    );
  }

  Widget _buildNoWeekWidget() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today, size: 48, color: Colors.grey),
            SizedBox(height: 16),
            Text('No current week found'),
          ],
        ),
      ),
    );
  }

  Widget _buildWeekContent(String weekId) {
    final gamesAsync = ref.watch(gamesByWeekProvider(weekId));
    final userPicksAsync = ref.watch(userPicksProvider(
        UserWeekPicks(userId: widget.userId, weekId: weekId)));
    final participantAsync = ref.watch(currentParticipantProvider(
        UserSeasonParticipant(
            userId: widget.userId, seasonId: widget.seasonId)));

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          _buildParticipantHeader(participantAsync),
          Expanded(
            child: _buildGamesSection(gamesAsync, userPicksAsync, weekId),
          ),
        ],
      ),
    );
  }

  Widget _buildParticipantHeader(
      AsyncValue<PoolParticipant?> participantAsync) {
    return participantAsync.when(
      loading: () => _buildParticipantLoadingCard(),
      error: (error, stack) => _buildParticipantErrorCard(error),
      data: (participant) {
        if (participant == null) {
          return _buildJoinPoolCard();
        }
        return _buildWelcomeCard(participant);
      },
    );
  }

  Widget _buildParticipantLoadingCard() {
    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 16 : 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue[50]!, Colors.blue[100]!],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          CircularProgressIndicator(strokeWidth: 2),
          SizedBox(width: 16),
          Text('Loading your pool status...'),
        ],
      ),
    );
  }

  Widget _buildParticipantErrorCard(dynamic error) {
    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 16 : 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red[50]!, Colors.red[100]!],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.error, color: Colors.red),
          const SizedBox(width: 16),
          Expanded(child: Text('Error: $error')),
        ],
      ),
    );
  }

  Widget _buildJoinPoolCard() {
    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 16 : 24),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [nflBlue.withOpacity(0.1), nflBlue.withOpacity(0.2)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nflBlue.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.sports_football, size: 48, color: nflBlue),
          const SizedBox(height: 16),
          const Text(
            'Join the NFL Pool!',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Make your picks and compete with your coworkers!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _joinPool,
            icon: const Icon(Icons.add),
            label: const Text('Join Pool'),
            style: ElevatedButton.styleFrom(
              backgroundColor: nflBlue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1));
  }

  Widget _buildWelcomeCard(PoolParticipant participant) {
    return Container(
      margin: EdgeInsets.all(widget.isMobile ? 16 : 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [nflGreen.withOpacity(0.1), nflGreen.withOpacity(0.2)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nflGreen.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: nflGreen,
              borderRadius: BorderRadius.circular(12),
            ),
            child:
                const Icon(Icons.emoji_events, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  participant.displayName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text('Score: ${participant.totalScore}'),
                    const SizedBox(width: 16),
                    Text('Rank: #${participant.currentRank}'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.1, end: 0);
  }

  Widget _buildGamesSection(
    AsyncValue<List<Game>> gamesAsync,
    AsyncValue<List<Pick>> userPicksAsync,
    String weekId,
  ) {
    return gamesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) =>
          Center(child: Text('Error loading games: $error')),
      data: (games) {
        if (games.isEmpty) {
          return const Center(
            child: Text('No games scheduled for this week'),
          );
        }

        return userPicksAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) =>
              Center(child: Text('Error loading picks: $error')),
          data: (userPicks) {
            final pickMap = {
              for (var pick in userPicks) pick.gameId: pick.pickedTeam
            };

            return Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.isMobile ? 16 : 24,
                      vertical: 8,
                    ),
                    itemCount: games.length,
                    itemBuilder: (context, index) {
                      final game = games[index];
                      return _buildGameCard(
                              game, pickMap[game.id], weekId, index)
                          .animate(delay: (index * 100).ms)
                          .fadeIn(duration: 400.ms)
                          .slideX(begin: 0.2, end: 0);
                    },
                  ),
                ),
                if (_selectedPicks.isNotEmpty && !_isSubmitting)
                  _buildSubmitButton(weekId),
                if (_isSubmitting) _buildSubmittingWidget(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildGameCard(
      Game game, String? existingPick, String weekId, int index) {
    final currentPick = _selectedPicks[game.id] ?? existingPick;
    final canPick = game.isPickable;

    return Container(
      margin: widget.isMobile
          ? const EdgeInsets.only(bottom: 16, left: 5, right: 5)
          : const EdgeInsets.only(bottom: 16, left: 60, right: 60),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: game.isCompleted
              ? nflGreen.withOpacity(0.3)
              : canPick
                  ? nflBlue.withOpacity(0.3)
                  : Colors.grey.withOpacity(0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Game status indicator
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: game.isCompleted
                    ? nflGreen
                    : canPick
                        ? nflBlue
                        : Colors.grey,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                game.isCompleted
                    ? 'FINAL'
                    : canPick
                        ? 'OPEN'
                        : 'CLOSED',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Team matchup with logos
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Away team
                Column(
                  children: [
                    TeamLogoService.getTeamLogo(game.awayTeam, size: 50),
                    const SizedBox(height: 8),
                    Text(
                      game.awayTeamAbbr,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 24),
                // VS indicator
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '@',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(''), // Spacer to align with team abbreviations
                  ],
                ),
                const SizedBox(width: 24),
                // Home team
                Column(
                  children: [
                    TeamLogoService.getTeamLogo(game.homeTeam, size: 50),
                    const SizedBox(height: 8),
                    Text(
                      game.homeTeamAbbr,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Game time
            Column(
              children: [
                Text(
                  _formatGameDateTime(game.gameTime),
                  style: TextStyle(
                    color: Colors.grey[800],
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  _formatGameTime(game.gameTime),
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),

            if (game.isCompleted) ...[
              const SizedBox(height: 12),
              Text(
                game.displayScore,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: nflGreen,
                ),
              ),
              if (existingPick != null)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: existingPick == game.winningTeam
                        ? nflGreen.withOpacity(0.1)
                        : nflRed.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color:
                          existingPick == game.winningTeam ? nflGreen : nflRed,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        existingPick == game.winningTeam
                            ? Icons.check_circle
                            : Icons.cancel,
                        color: existingPick == game.winningTeam
                            ? nflGreen
                            : nflRed,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Picked: $existingPick',
                        style: TextStyle(
                          color: existingPick == game.winningTeam
                              ? nflGreen
                              : nflRed,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ] else if (canPick) ...[
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _buildTeamPickButton(
                      game.awayTeam,
                      game.awayTeamAbbr,
                      currentPick == game.awayTeam,
                      () => _selectPick(game, game.awayTeam),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: const Text(
                      'VS',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildTeamPickButton(
                      game.homeTeam,
                      game.homeTeamAbbr,
                      currentPick == game.homeTeam,
                      () => _selectPick(game, game.homeTeam),
                    ),
                  ),
                ],
              ),
            ] else ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock, color: Colors.grey[600], size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Pick deadline passed',
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              if (existingPick != null)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Your pick: $existingPick',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTeamPickButton(
      String teamName, String teamAbbr, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? nflBlue : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? nflBlue : Colors.grey[300]!,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: nflBlue.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TeamLogoService.getTeamLogo(teamName, size: 45),
            const SizedBox(height: 8),
            Text(
              teamAbbr,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSubmitButton(String weekId) {
    return Container(
      padding: EdgeInsets.all(widget.isMobile ? 16 : 24),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () => _submitPicks(weekId),
          icon: const Icon(Icons.send),
          label: Text(
              'Submit ${_selectedPicks.length} Pick${_selectedPicks.length == 1 ? '' : 's'}'),
          style: ElevatedButton.styleFrom(
            backgroundColor: nflGreen,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            elevation: 4,
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildSubmittingWidget() {
    return Container(
      padding: EdgeInsets.all(widget.isMobile ? 16 : 24),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(strokeWidth: 2),
          SizedBox(width: 16),
          Text('Submitting picks...'),
        ],
      ),
    );
  }

  void _selectPick(Game game, String team) {
    setState(() {
      _selectedPicks[game.id] = team;
    });
  }

  String _formatGameDateTime(DateTime gameTime) {
    // Game times are already stored in correct timezone, no conversion needed
    // Format as "Day, MMM d • h:mm PM PST"
    final dayFormatter = DateFormat('EEEE, MMM d');
    final timeFormatter = DateFormat('h:mm a');

    return '${dayFormatter.format(gameTime)} • ${timeFormatter.format(gameTime)} PST';
  }

  String _formatGameTime(DateTime gameTime) {
    final now = DateTime.now();
    final difference = gameTime.difference(now);

    if (difference.isNegative) {
      return 'Game started';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ${difference.inHours % 24}h remaining';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ${difference.inMinutes % 60}m remaining';
    } else {
      return '${difference.inMinutes}m remaining';
    }
  }

  Future<void> _joinPool() async {
    // Implementation similar to previous version
    // Using existing join pool logic
  }

  Future<void> _submitPicks(String weekId) async {
    if (_selectedPicks.isEmpty) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      for (final entry in _selectedPicks.entries) {
        final gameId = entry.key;
        final pickedTeam = entry.value;

        final games = await NFLPoolService.getGamesByWeek(weekId);
        final game = games.firstWhere((g) => g.id == gameId);

        final pick = Pick(
          id: '',
          userId: widget.userId,
          gameId: gameId,
          weekId: weekId,
          seasonId: widget.seasonId,
          pickedTeam: pickedTeam,
          pickedTeamAbbr: pickedTeam == game.homeTeam
              ? game.homeTeamAbbr
              : game.awayTeamAbbr,
          submittedAt: DateTime.now(),
        );

        await NFLPoolService.submitPick(pick);
      }

      setState(() {
        _selectedPicks.clear();
        _isSubmitting = false;
      });

      ref.refresh(userPicksProvider(
          UserWeekPicks(userId: widget.userId, weekId: weekId)));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Picks submitted successfully!'),
            backgroundColor: nflGreen,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting picks: $e'),
            backgroundColor: nflRed,
          ),
        );
      }
    }
  }
}
