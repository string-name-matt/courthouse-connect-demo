import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import '../../../utils/utils.dart';
import '../providers/game_provider.dart';
import '../providers/participant_provider.dart';
import '../providers/week_provider.dart';
import '../services/nfl_pool_service.dart';

class PicksOverviewTab extends ConsumerStatefulWidget {
  final String seasonId;
  final bool isTablet;
  final bool isMobile;

  const PicksOverviewTab({
    super.key,
    required this.seasonId,
    required this.isTablet,
    required this.isMobile,
  });

  @override
  ConsumerState<PicksOverviewTab> createState() => _PicksOverviewTabState();
}

class _PicksOverviewTabState extends ConsumerState<PicksOverviewTab> {
  static const Color nflBlue = Color(0xFF013369);
  static const Color nflRed = Color(0xFFD50A0A);
  static const Color nflGreen = Color(0xFF1B5E20);
  static const Color nflSilver = Color(0xFFA5ACAF);

  Week? selectedWeek;

  @override
  Widget build(BuildContext context) {
    final participantsAsync = ref.watch(leaderboardProvider(widget.seasonId));
    final weeksAsync = ref.watch(weeksBySeasonProvider(widget.seasonId));
    final isMobileDevice = isMobile(context);

    return Container(
      padding: EdgeInsets.all(isMobileDevice ? 8 : 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          weeksAsync.when(
            loading: () => const Center(
                child: CircularProgressIndicator(color: Colors.white)),
            error: (error, stack) =>
                _buildErrorState('Failed to load weeks: $error'),
            data: (weeks) {
              if (weeks.isEmpty) {
                return _buildErrorState('No weeks found');
              }

              // Set default selected week if not set - prioritize available weeks
              selectedWeek ??=
                  weeks.where((week) => _isWeekAvailable(week)).isNotEmpty
                      ? weeks.firstWhere(
                          (week) => week.isActive && _isWeekAvailable(week),
                          orElse: () => weeks.firstWhere(
                            (week) => _isWeekAvailable(week),
                            orElse: () => weeks.first,
                          ),
                        )
                      : weeks.first;

              return Expanded(
                child: Column(
                  children: [
                    _buildWeekSelector(weeks),
                    const SizedBox(height: 16),
                    Expanded(
                      child: participantsAsync.when(
                        loading: () => _buildLoadingState(),
                        error: (error, stack) =>
                            _buildErrorState(error.toString()),
                        data: (participants) =>
                            _buildWeeklyPicksView(participants),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.grid_view,
                color: Colors.blueGrey,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Picks Overview',
              style: TextStyle(
                color: Colors.blueGrey,
                fontSize: widget.isMobile ? 14 : 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'View everyone\'s picks for each game by week',
          style: TextStyle(
            color: Colors.blueGrey.withOpacity(0.8),
            fontSize: widget.isMobile ? 11 : 12,
          ),
        ),
      ],
    );
  }

  Widget _buildWeekSelector(List<Week> weeks) {
    final isMobileDevice = isMobile(context);
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: weeks.map((week) {
            final isSelected = selectedWeek?.id == week.id;
            final isAvailable = _isWeekAvailable(week);

            return GestureDetector(
              onTap: isAvailable
                  ? () {
                      setState(() {
                        selectedWeek = week;
                      });
                    }
                  : null,
              child: Container(
                margin: const EdgeInsets.all(4),
                padding: EdgeInsets.symmetric(
                  horizontal: isMobileDevice ? 12 : 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Week ${week.weekNumber}',
                      style: TextStyle(
                        color: !isAvailable
                            ? Colors.blueGrey.withOpacity(0.4)
                            : isSelected
                                ? nflBlue
                                : Colors.black.withOpacity(0.6),
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                        fontSize: isMobileDevice ? 12 : 14,
                      ),
                    ),
                    if (!isAvailable) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.lock,
                        size: isMobileDevice ? 12 : 14,
                        color: Colors.blueGrey.withOpacity(0.4),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildWeeklyPicksView(List<PoolParticipant> participants) {
    if (selectedWeek == null) {
      return _buildErrorState('No week selected');
    }

    final gamesAsync = ref.watch(gamesByWeekProvider(selectedWeek!.id));

    return gamesAsync.when(
      loading: () => _buildLoadingState(),
      error: (error, stack) => _buildErrorState('Failed to load games: $error'),
      data: (games) {
        if (games.isEmpty) {
          return _buildErrorState('No games found for this week');
        }

        return _buildGamePicksTable(participants, games);
      },
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 16),
          Text(
            'Loading picks overview...',
            style: TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          Text(
            'Error loading picks overview',
            style: TextStyle(
              color: Colors.white,
              fontSize: widget.isMobile ? 16 : 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: const TextStyle(color: Colors.white70),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildGamePicksTable(
      List<PoolParticipant> participants, List<Game> games) {
    if (participants.isEmpty) {
      return const Center(
        child: Text(
          'No participants found',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.6)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(
          child: _buildDataTable(participants, games),
        ),
      ),
    );
  }

  Widget _buildDataTable(List<PoolParticipant> participants, List<Game> games) {
    return DataTable(
      headingRowColor: WidgetStateProperty.all(nflBlue.withOpacity(0.15)),
      dataRowColor: WidgetStateProperty.all(Colors.transparent),
      horizontalMargin: 12,
      columnSpacing: widget.isMobile ? 16 : 24,
      headingTextStyle: TextStyle(
        color: nflBlue.withOpacity(0.9),
        fontWeight: FontWeight.bold,
        fontSize: widget.isMobile ? 10 : 12,
      ),
      dataTextStyle: TextStyle(
        fontSize: widget.isMobile ? 9 : 11,
        color: Colors.grey.shade800,
      ),
      columns: [
        DataColumn(
          label: SizedBox(
            width: widget.isMobile ? 80 : 120,
            child: const Text('Player'),
          ),
        ),
        ...games.map((game) => DataColumn(
              label: SizedBox(
                width: widget.isMobile ? 60 : 80,
                child: Text(
                  '${game.awayTeamAbbr}\nvs\n${game.homeTeamAbbr}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: widget.isMobile ? 8 : 10,
                  ),
                ),
              ),
            )),
      ],
      rows: participants.map((participant) {
        return DataRow(
          cells: [
            DataCell(
              SizedBox(
                width: widget.isMobile ? 80 : 120,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      participant.displayName,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!widget.isMobile)
                      Text(
                        'Score: ${participant.totalScore}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 10,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            ...games.map((game) {
              return DataCell(
                SizedBox(
                  width: widget.isMobile ? 60 : 80,
                  child: _buildGamePickCell(participant, game),
                ),
              );
            }),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildGamePickCell(PoolParticipant participant, Game game) {
    return FutureBuilder<GamePickStatus>(
      future: _getGamePickStatus(participant.userId, game),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white.withOpacity(0.5),
            ),
          );
        }

        if (snapshot.hasError) {
          return Icon(
            Icons.error,
            size: 16,
            color: Colors.red.withOpacity(0.7),
          );
        }

        final status = snapshot.data ?? GamePickStatus.noPick();
        return _buildPickStatusWidget(status, game);
      },
    );
  }

  Widget _buildPickStatusWidget(GamePickStatus status, Game game) {
    final isMobileDevice = isMobile(context);
    if (game.isCompleted) {
      // Game is finished - show actual picks with results
      if (status.hasPick) {
        final isCorrect = status.pickedTeam == game.winningTeam;
        return Tooltip(
          message: isCorrect ? 'Correct pick' : 'Incorrect pick',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: (isCorrect ? Colors.green : Colors.red).withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: isCorrect ? Colors.green.shade700 : Colors.red.shade700,
                width: 1,
              ),
            ),
            child: Text(
              status.pickedTeamAbbr,
              style: TextStyle(
                color: isCorrect ? Colors.green.shade800 : Colors.red.shade800,
                fontWeight: FontWeight.bold,
                fontSize: isMobileDevice ? 10 : 12,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        );
      } else {
        return Tooltip(
          message: 'No pick made',
          child: Icon(
            Icons.remove,
            size: isMobileDevice ? 16 : 18,
            color: Colors.grey.shade600,
          ),
        );
      }
    } else {
      // Game hasn't finished - only show if pick was made or not
      if (status.hasPick) {
        return Tooltip(
          message: 'Pick made',
          child: Icon(
            Icons.check_circle,
            size: isMobileDevice ? 18 : 20,
            color: Colors.green.shade700,
          ),
        );
      } else {
        String tooltip = 'No pick made';
        if (DateTime.now().isAfter(game.gameTime)) {
          tooltip = 'No pick made (game started)';
        }

        return Tooltip(
          message: tooltip,
          child: Icon(
            Icons.close,
            size: isMobileDevice ? 18 : 20,
            color: Colors.red.shade700,
          ),
        );
      }
    }
  }

  /// Determines if a week is available for viewing
  /// A week is available if:
  /// - It's completed, OR
  /// - It's currently active, OR
  /// - It has started (current time >= start date)
  bool _isWeekAvailable(Week week) {
    final now = DateTime.now();
    return week.isCompleted ||
        week.isActive ||
        now.isAfter(week.startDate) ||
        now.isAtSameMomentAs(week.startDate);
  }

  Future<GamePickStatus> _getGamePickStatus(String userId, Game game) async {
    try {
      final picks =
          await NFLPoolService.getUserPicksForWeek(userId, selectedWeek!.id);

      // Find the pick for this specific game
      final gamePick =
          picks.where((pick) => pick.gameId == game.id).firstOrNull;

      if (gamePick == null) {
        return GamePickStatus.noPick();
      }

      return GamePickStatus.withPick(
        pickedTeam: gamePick.pickedTeam,
        pickedTeamAbbr: gamePick.pickedTeamAbbr,
        isCorrect: gamePick.isCorrect,
      );
    } catch (e) {
      return GamePickStatus.noPick();
    }
  }
}

class GamePickStatus {
  final bool hasPick;
  final String pickedTeam;
  final String pickedTeamAbbr;
  final bool? isCorrect;

  GamePickStatus._({
    required this.hasPick,
    required this.pickedTeam,
    required this.pickedTeamAbbr,
    required this.isCorrect,
  });

  factory GamePickStatus.noPick() => GamePickStatus._(
        hasPick: false,
        pickedTeam: '',
        pickedTeamAbbr: '',
        isCorrect: null,
      );

  factory GamePickStatus.withPick({
    required String pickedTeam,
    required String pickedTeamAbbr,
    required bool? isCorrect,
  }) =>
      GamePickStatus._(
        hasPick: true,
        pickedTeam: pickedTeam,
        pickedTeamAbbr: pickedTeamAbbr,
        isCorrect: isCorrect,
      );
}
