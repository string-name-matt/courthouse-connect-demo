import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';
import '../services/nfl_pool_service.dart';

class LeaderboardWidget extends ConsumerStatefulWidget {
  final List<PoolParticipant> participants;
  final String seasonId;
  final bool isTablet;
  final bool showStatistics;

  const LeaderboardWidget({
    super.key,
    required this.participants,
    required this.seasonId,
    this.isTablet = false,
    this.showStatistics = false,
  });

  @override
  ConsumerState<LeaderboardWidget> createState() => _LeaderboardWidgetState();
}

class _LeaderboardWidgetState extends ConsumerState<LeaderboardWidget>
    with TickerProviderStateMixin {
  late AnimationController _rankAnimationController;
  late AnimationController _trophyAnimationController;
  late AnimationController _statisticsAnimationController;

  final Map<String, bool> _expandedRows = {};
  final Map<String, List<Pick>> _participantPicks = {};
  final Map<String, ParticipantStatistics> _participantStats = {};
  bool _showWeeklyView = false;
  String? _selectedWeekId;

  // Premium colors
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color darkGray = Color(0xFF1F2937);
  static const Color lightGray = Color(0xFFF3F4F6);
  static const Color bronzeColor = Color(0xFFCD7F32);
  static const Color silverColor = Color(0xFFC0C0C0);

  @override
  void initState() {
    super.initState();
    _rankAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _trophyAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _statisticsAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _rankAnimationController.forward();
    _trophyAnimationController.repeat(reverse: true);

    if (widget.showStatistics) {
      _statisticsAnimationController.forward();
      _loadStatistics();
    }
  }

  @override
  void dispose() {
    _rankAnimationController.dispose();
    _trophyAnimationController.dispose();
    _statisticsAnimationController.dispose();
    super.dispose();
  }

  Future<void> _loadStatistics() async {
    for (final participant in widget.participants) {
      final picks = await NFLPoolService.getPicksByUser(
          participant.userId, widget.seasonId);
      setState(() {
        _participantPicks[participant.id] = picks;
        _participantStats[participant.id] = _calculateStatistics(picks);
      });
    }
  }

  ParticipantStatistics _calculateStatistics(List<Pick> picks) {
    final completedPicks = picks.where((p) => p.isCorrect != null).toList();
    final correctPicks =
        completedPicks.where((p) => p.isCorrect == true).length;
    final totalPicks = completedPicks.length;
    final winPercentage =
        totalPicks > 0 ? (correctPicks / totalPicks) * 100 : 0.0;

    // Calculate streak
    int currentStreak = 0;
    bool isWinStreak = false;
    for (int i = completedPicks.length - 1; i >= 0; i--) {
      final pick = completedPicks[i];
      if (i == completedPicks.length - 1) {
        isWinStreak = pick.isCorrect == true;
        currentStreak = 1;
      } else {
        if ((isWinStreak && pick.isCorrect == true) ||
            (!isWinStreak && pick.isCorrect == false)) {
          currentStreak++;
        } else {
          break;
        }
      }
    }

    return ParticipantStatistics(
      winPercentage: winPercentage,
      totalPicks: totalPicks,
      correctPicks: correctPicks,
      currentStreak: currentStreak,
      isWinStreak: isWinStreak,
      weeklyPerformance: _calculateWeeklyPerformance(picks),
    );
  }

  List<WeeklyPerformance> _calculateWeeklyPerformance(List<Pick> picks) {
    final weeklyPicks = <String, List<Pick>>{};
    for (final pick in picks) {
      weeklyPicks.putIfAbsent(pick.weekId, () => []).add(pick);
    }

    return weeklyPicks.entries.map((entry) {
      final weekPicks = entry.value.where((p) => p.isCorrect != null).toList();
      final correct = weekPicks.where((p) => p.isCorrect == true).length;
      final total = weekPicks.length;

      return WeeklyPerformance(
        weekId: entry.key,
        correctPicks: correct,
        totalPicks: total,
        percentage: total > 0 ? (correct / total) * 100 : 0.0,
      );
    }).toList()
      ..sort((a, b) => a.weekId.compareTo(b.weekId));
  }

  Future<String> _getOverallRecord(PoolParticipant participant) async {
    try {
      final picks = await NFLPoolService.getPicksByUser(
          participant.userId, widget.seasonId);
      
      // Only count picks that have been resolved (not null)
      final completedPicks = picks.where((p) => p.isCorrect != null).toList();
      final wins = completedPicks.where((p) => p.isCorrect == true).length;
      final losses = completedPicks.length - wins;
      
      return '$wins-$losses';
    } catch (e) {
      return '0-0';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.showStatistics) {
      return _buildStatisticsView();
    }

    return Column(
      children: [
        _buildHeader(),
        const SizedBox(height: 16),
        _buildViewToggle(),
        const SizedBox(height: 16),
        Expanded(
          child: _buildLeaderboardList(),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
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
          AnimatedBuilder(
            animation: _trophyAnimationController,
            builder: (context, child) {
              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primaryGold.withOpacity(
                      0.2 + (_trophyAnimationController.value * 0.1)),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: primaryGold.withOpacity(
                          0.3 + (_trophyAnimationController.value * 0.2)),
                      blurRadius: 8 + (_trophyAnimationController.value * 4),
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.leaderboard,
                  color: primaryGold,
                  size: widget.isTablet ? 32 : 28,
                ),
              );
            },
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Leaderboard',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: widget.isTablet ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${widget.participants.length} participants',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: widget.isTablet ? 14 : 12,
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
              'LIVE',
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
    );
  }

  Widget _buildViewToggle() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: lightGray,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _showWeeklyView = false;
                });
                HapticFeedback.selectionClick();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: !_showWeeklyView ? primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Season Total',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: !_showWeeklyView ? Colors.white : darkGray,
                    fontWeight: FontWeight.bold,
                    fontSize: widget.isTablet ? 14 : 12,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _showWeeklyView = true;
                });
                HapticFeedback.selectionClick();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: _showWeeklyView ? primaryBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Weekly View',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _showWeeklyView ? Colors.white : darkGray,
                    fontWeight: FontWeight.bold,
                    fontSize: widget.isTablet ? 14 : 12,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardList() {
    final sortedParticipants = List<PoolParticipant>.from(widget.participants)
      ..sort((a, b) => b.totalScore.compareTo(a.totalScore));

    return AnimatedBuilder(
      animation: _rankAnimationController,
      builder: (context, child) {
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          itemCount: sortedParticipants.length,
          itemBuilder: (context, index) {
            final participant = sortedParticipants[index];
            final rank = index + 1;
            final isExpanded = _expandedRows[participant.id] ?? false;

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: _buildParticipantCard(participant, rank, isExpanded),
            )
                .animate(delay: (index * 100).ms)
                .slideX(
                  begin: _rankAnimationController.value - 1,
                  end: 0,
                  curve: Curves.elasticOut,
                )
                .fadeIn(duration: 600.ms);
          },
        );
      },
    );
  }

  Widget _buildParticipantCard(
      PoolParticipant participant, int rank, bool isExpanded) {
    final isTopThree = rank <= 3;
    final trophyColor = rank == 1
        ? primaryGold
        : rank == 2
            ? silverColor
            : bronzeColor;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isTopThree ? trophyColor.withOpacity(0.3) : Colors.grey[200]!,
          width: isTopThree ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isTopThree
                ? trophyColor.withOpacity(0.1)
                : Colors.black.withOpacity(0.05),
            blurRadius: isTopThree ? 12 : 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _expandedRows[participant.id] = !isExpanded;
              });
              HapticFeedback.selectionClick();
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _buildRankIndicator(rank, trophyColor, isTopThree),
                  const SizedBox(width: 16),
                  _buildParticipantInfo(participant),
                  const SizedBox(width: 16),
                  _buildScoreSection(participant),
                  const SizedBox(width: 8),
                  Icon(
                    isExpanded ? Icons.expand_less : Icons.expand_more,
                    color: Colors.grey[600],
                  ),
                ],
              ),
            ),
          ),
          if (isExpanded) _buildExpandedContent(participant),
        ],
      ),
    );
  }

  Widget _buildRankIndicator(int rank, Color trophyColor, bool isTopThree) {
    if (isTopThree) {
      return AnimatedBuilder(
        animation: _trophyAnimationController,
        builder: (context, child) {
          return Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [
                  trophyColor.withOpacity(
                      0.8 + (_trophyAnimationController.value * 0.2)),
                  trophyColor.withOpacity(0.6),
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: trophyColor.withOpacity(
                      0.4 + (_trophyAnimationController.value * 0.2)),
                  blurRadius: 8 + (_trophyAnimationController.value * 4),
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              rank == 1 ? Icons.emoji_events : Icons.military_tech,
              color: Colors.white,
              size: widget.isTablet ? 28 : 24,
            ),
          );
        },
      );
    }

    return Container(
      width: 50,
      height: 50,
      decoration: const BoxDecoration(
        color: primaryBlue,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          rank.toString(),
          style: TextStyle(
            color: Colors.white,
            fontSize: widget.isTablet ? 18 : 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildParticipantInfo(PoolParticipant participant) {
    final stats = _participantStats[participant.id];
    
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            participant.displayName,
            style: TextStyle(
              fontSize: widget.isTablet ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: darkGray,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          FutureBuilder<String>(
            future: _getOverallRecord(participant),
            builder: (context, snapshot) {
              if (snapshot.hasData) {
                final record = snapshot.data!;
                return Text(
                  'Overall Record: $record',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                );
              } else if (stats != null) {
                // Use cached stats if available
                final wins = stats.correctPicks;
                final losses = stats.totalPicks - stats.correctPicks;
                return Text(
                  'Overall Record: $wins-$losses',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                );
              } else {
                return Text(
                  'Loading record...',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[400],
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildScoreSection(PoolParticipant participant) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          participant.totalScore.toString(),
          style: TextStyle(
            fontSize: widget.isTablet ? 24 : 20,
            fontWeight: FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        Text(
          'points',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildExpandedContent(PoolParticipant participant) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: lightGray.withOpacity(0.5),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWeeklyScores(participant),
          const SizedBox(height: 16),
          _buildPickHistory(participant),
        ],
      ),
    );
  }

  Widget _buildWeeklyScores(PoolParticipant participant) {
    final weeklyScores = participant.weeklyScores.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Weekly Scores',
          style: TextStyle(
            fontSize: widget.isTablet ? 16 : 14,
            fontWeight: FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 60,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: weeklyScores.length,
            itemBuilder: (context, index) {
              final entry = weeklyScores[index];
              final isHighest =
                  entry.value == weeklyScores.map((e) => e.value).reduce(max);

              return Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color:
                      isHighest ? successGreen.withOpacity(0.1) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isHighest ? successGreen : Colors.grey[300]!,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'W${index + 1}',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      entry.value.toString(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isHighest ? successGreen : primaryBlue,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPickHistory(PoolParticipant participant) {
    final picks = _participantPicks[participant.id] ?? [];
    final recentPicks = picks.take(5).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Picks',
          style: TextStyle(
            fontSize: widget.isTablet ? 16 : 14,
            fontWeight: FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        const SizedBox(height: 8),
        if (recentPicks.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'No picks yet',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          )
        else
          ...recentPicks.map((pick) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: pick.isCorrect == null
                            ? Colors.grey[400]
                            : pick.isCorrect == true
                                ? successGreen
                                : dangerRed,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        pick.pickedTeam,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (pick.pointsEarned > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: successGreen.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+${pick.pointsEarned}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: successGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
              )),
      ],
    );
  }

  Widget _buildStatisticsView() {
    return AnimatedBuilder(
      animation: _statisticsAnimationController,
      builder: (context, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatisticsHeader(),
              const SizedBox(height: 24),
              _buildOverallStats(),
              const SizedBox(height: 24),
              _buildWinPercentageChart(),
              const SizedBox(height: 24),
              _buildWeeklyPerformanceChart(),
              const SizedBox(height: 24),
              _buildTopPerformers(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatisticsHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryBlue, primaryBlue.withOpacity(0.8)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.analytics, color: primaryGold, size: 32),
          const SizedBox(width: 16),
          Text(
            'Pool Statistics',
            style: TextStyle(
              color: Colors.white,
              fontSize: widget.isTablet ? 24 : 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallStats() {
    final totalParticipants = widget.participants.length;
    final totalPicks = _participantPicks.values.expand((picks) => picks).length;
    final correctPicks = _participantPicks.values
        .expand((picks) => picks)
        .where((pick) => pick.isCorrect == true)
        .length;
    final overallAccuracy =
        totalPicks > 0 ? (correctPicks / totalPicks) * 100 : 0.0;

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
            'Overall Statistics',
            style: TextStyle(
              fontSize: widget.isTablet ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                    'Participants', totalParticipants.toString(), Icons.people),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard('Total Picks', totalPicks.toString(),
                    Icons.sports_football),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildStatCard('Correct Picks', correctPicks.toString(),
                    Icons.check_circle),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard('Accuracy',
                    '${overallAccuracy.toStringAsFixed(1)}%', Icons.analytics),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: lightGray.withOpacity(0.5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: primaryBlue, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: widget.isTablet ? 20 : 18,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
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
    );
  }

  Widget _buildWinPercentageChart() {
    final chartData = widget.participants.take(10).map((participant) {
      final stats = _participantStats[participant.id];
      return BarChartGroupData(
        x: widget.participants.indexOf(participant),
        barRods: [
          BarChartRodData(
            toY: stats?.winPercentage ?? 0,
            color: primaryBlue,
            width: 16,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ],
      );
    }).toList();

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
            'Win Percentage by Participant',
            style: TextStyle(
              fontSize: widget.isTablet ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                barGroups: chartData,
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        if (value.toInt() < widget.participants.length) {
                          final participant =
                              widget.participants[value.toInt()];
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              participant.displayName.split(' ').first,
                              style: const TextStyle(fontSize: 10),
                            ),
                          );
                        }
                        return const Text('');
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyPerformanceChart() {
    // Get weekly performance data for top 5 participants
    final topParticipants = widget.participants.take(5).toList();
    final lineChartData = <LineChartBarData>[];
    final colors = [
      primaryBlue,
      successGreen,
      warningOrange,
      dangerRed,
      primaryGold
    ];

    for (int i = 0; i < topParticipants.length; i++) {
      final participant = topParticipants[i];
      final stats = _participantStats[participant.id];
      if (stats != null) {
        final spots = stats.weeklyPerformance.asMap().entries.map((entry) {
          return FlSpot(entry.key.toDouble(), entry.value.percentage);
        }).toList();

        lineChartData.add(
          LineChartBarData(
            spots: spots,
            color: colors[i % colors.length],
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(show: false),
          ),
        );
      }
    }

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
            'Weekly Performance Trends',
            style: TextStyle(
              fontSize: widget.isTablet ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: LineChart(
              LineChartData(
                lineBarsData: lineChartData,
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 40),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          'W${value.toInt() + 1}',
                          style: const TextStyle(fontSize: 10),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: true),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopPerformers() {
    final sortedByWinRate = widget.participants.where((p) {
      final stats = _participantStats[p.id];
      return stats != null && stats.totalPicks >= 5; // Minimum picks threshold
    }).toList()
      ..sort((a, b) {
        final aStats = _participantStats[a.id]!;
        final bStats = _participantStats[b.id]!;
        return bStats.winPercentage.compareTo(aStats.winPercentage);
      });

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
            'Top Performers by Accuracy',
            style: TextStyle(
              fontSize: widget.isTablet ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          ...sortedByWinRate.take(5).map((participant) {
            final stats = _participantStats[participant.id]!;
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: lightGray.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      participant.displayName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: primaryBlue,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${stats.winPercentage.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${stats.correctPicks}/${stats.totalPicks}',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// Data models for statistics
class ParticipantStatistics {
  final double winPercentage;
  final int totalPicks;
  final int correctPicks;
  final int currentStreak;
  final bool isWinStreak;
  final List<WeeklyPerformance> weeklyPerformance;

  ParticipantStatistics({
    required this.winPercentage,
    required this.totalPicks,
    required this.correctPicks,
    required this.currentStreak,
    required this.isWinStreak,
    required this.weeklyPerformance,
  });
}

class WeeklyPerformance {
  final String weekId;
  final int correctPicks;
  final int totalPicks;
  final double percentage;

  WeeklyPerformance({
    required this.weekId,
    required this.correctPicks,
    required this.totalPicks,
    required this.percentage,
  });
}
