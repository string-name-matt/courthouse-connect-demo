import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../models/nfl_pool/game_model.dart';
import '../../../../models/nfl_pool/week_model.dart';
import '../../../../utils/utils.dart';
import '../../providers/week_provider.dart';
import '../../providers/game_provider.dart';
import '../../services/scoring_service.dart';

class ScoreOverrideScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;

  const ScoreOverrideScreen({
    super.key,
    required this.seasonId,
    required this.userId,
  });

  @override
  ConsumerState<ScoreOverrideScreen> createState() => _ScoreOverrideScreenState();
}

class _ScoreOverrideScreenState extends ConsumerState<ScoreOverrideScreen> {
  String? _selectedWeekId;
  bool _isUpdating = false;
  final Set<String> _updatingGames = {};

  // Colors
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color successGreen = Color(0xFF10B981);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color lightGray = Color(0xFFF3F4F6);

  @override
  Widget build(BuildContext context) {
    final isTabletDevice = isTablet(context);
    final weeksAsync = ref.watch(weeksBySeasonProvider(widget.seasonId));

    return Scaffold(
      backgroundColor: lightGray,
      appBar: AppBar(
        backgroundColor: warningOrange,
        foregroundColor: Colors.white,
        title: const Text('Score Override'),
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
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.extended(
            onPressed: _selectedWeekId != null ? () => _recalculateScores() : null,
            backgroundColor: primaryBlue,
            icon: const Icon(Icons.calculate),
            label: const Text('Recalculate Scores'),
            heroTag: "recalculate",
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            onPressed: _selectedWeekId != null ? () => _autoUpdateScores() : null,
            backgroundColor: successGreen,
            icon: const Icon(Icons.refresh),
            label: const Text('Auto-Update from ESPN'),
            heroTag: "auto_update",
          ),
        ],
      ),
    );
  }

  Widget _buildContent(List<Week> weeks, bool isTabletDevice) {
    if (weeks.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.sports_football, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No weeks found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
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
              Icons.edit_note,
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
                  'Score Override',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTabletDevice ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Manually set game winners and scores',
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
              'ADMIN',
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

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: games.length,
      itemBuilder: (context, index) {
        final game = games[index];
        return _buildGameCard(game, isTabletDevice, index);
      },
    );
  }

  Widget _buildGameCard(Game game, bool isTabletDevice, int index) {
    final isUpdating = _updatingGames.contains(game.id);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: game.isCompleted ? successGreen : Colors.grey[200]!,
          width: game.isCompleted ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: game.isCompleted 
                ? successGreen.withOpacity(0.1)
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
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: game.isCompleted ? successGreen : primaryBlue,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    game.isCompleted ? 'FINAL' : 'SCHEDULED',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
                const Spacer(),
                if (isUpdating)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: () => _showScoreDialog(game),
                    icon: const Icon(Icons.edit, size: 16),
                    label: const Text('Set Score'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: warningOrange,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            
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
              'Game Time: ${game.gameTime.toString().split('.')[0]}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            
            if (game.isCompleted && game.homeScore != null && game.awayScore != null) ...[ 
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: successGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: successGreen.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Final Score:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                        Text(
                          '${game.awayTeamAbbr} ${game.awayScore} - ${game.homeScore} ${game.homeTeamAbbr}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: successGreen,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Winner:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                        Text(
                          game.winningTeam ?? 'Not set',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: successGreen,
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
      ),
    ).animate(delay: (index * 50).ms)
        .fadeIn(duration: 400.ms)
        .slideX(begin: 0.2, end: 0);
  }

  Future<void> _showScoreDialog(Game game) async {
    final homeScoreController = TextEditingController(text: game.homeScore?.toString() ?? '');
    final awayScoreController = TextEditingController(text: game.awayScore?.toString() ?? '');
    String? selectedWinner = game.winningTeam;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Set Game Score'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${game.awayTeam} @ ${game.homeTeam}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Text(game.awayTeamAbbr, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: awayScoreController,
                          decoration: const InputDecoration(
                            labelText: 'Away Score',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: [
                        Text(game.homeTeamAbbr, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: homeScoreController,
                          decoration: const InputDecoration(
                            labelText: 'Home Score',
                            border: OutlineInputBorder(),
                          ),
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const Text('Winner:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text(game.awayTeam),
                      value: game.awayTeam,
                      groupValue: selectedWinner,
                      onChanged: (value) => setDialogState(() => selectedWinner = value),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: RadioListTile<String>(
                      title: Text(game.homeTeam),
                      value: game.homeTeam,
                      groupValue: selectedWinner,
                      onChanged: (value) => setDialogState(() => selectedWinner = value),
                    ),
                  ),
                ],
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
                final homeScore = int.tryParse(homeScoreController.text);
                final awayScore = int.tryParse(awayScoreController.text);
                
                if (homeScore != null && awayScore != null && selectedWinner != null) {
                  Navigator.of(context).pop();
                  _updateGameScore(game, selectedWinner!, homeScore, awayScore);
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: warningOrange),
              child: const Text('Update Score'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateGameScore(Game game, String winner, int homeScore, int awayScore) async {
    setState(() {
      _updatingGames.add(game.id);
    });

    try {
      await ScoringService.manualGameUpdate(
        gameId: game.id,
        winningTeam: winner,
        homeScore: homeScore,
        awayScore: awayScore,
        adminUserId: widget.userId,
      );

      // Refresh the games list
      if (_selectedWeekId != null) {
        ref.refresh(gamesByWeekProvider(_selectedWeekId!));
      }

      _showSuccess('Game score updated successfully');
    } catch (e) {
      _showError('Failed to update game score: $e');
    } finally {
      setState(() {
        _updatingGames.remove(game.id);
      });
    }
  }

  Future<void> _recalculateScores() async {
    if (_selectedWeekId == null) return;

    // Confirm with user
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Recalculate Scores'),
        content: const Text(
          'This will recalculate all participant scores for the selected week based on current game results.\n\n'
          'This will:\n'
          '• Mark picks as correct/incorrect\n'
          '• Update points earned\n'
          '• Update participant total scores\n'
          '• Update leaderboard rankings\n\n'
          'Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: primaryBlue),
            child: const Text('Recalculate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      await ScoringService.calculateWeeklyScores(_selectedWeekId!);
      
      _showSuccess('Scores recalculated successfully! Check the leaderboard for updated points.');
    } catch (e) {
      _showError('Failed to recalculate scores: $e');
    } finally {
      setState(() {
        _isUpdating = false;
      });
    }
  }

  Future<void> _autoUpdateScores() async {
    if (_selectedWeekId == null) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      await ScoringService.updateGameScoresFromAPI(_selectedWeekId!);
      
      // Refresh the games list
      ref.refresh(gamesByWeekProvider(_selectedWeekId!));
      
      _showSuccess('Scores updated automatically from ESPN');
    } catch (e) {
      _showError('Failed to auto-update scores: $e');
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
        title: const Text('Score Override Help'),
        content: const Text(
          'Use this screen to:\n\n'
          '• Manually set game scores and winners\n'
          '• Auto-update scores from ESPN API\n'
          '• Override incorrect automatic scoring\n'
          '• Manage completed game results\n\n'
          'Changes will automatically recalculate participant scores and rankings.',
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