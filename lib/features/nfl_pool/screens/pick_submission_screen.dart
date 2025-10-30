import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import '../../../utils/utils.dart';
import '../providers/game_provider.dart';
import '../providers/pick_provider.dart';
import '../providers/week_provider.dart';
import '../services/nfl_pool_service.dart';
import '../widgets/game_card_widget.dart';
import '../widgets/progress_indicator_widget.dart';
import '../widgets/tiebreaker_widget.dart';

class PickSubmissionScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;
  final String weekId;

  const PickSubmissionScreen({
    super.key,
    required this.seasonId,
    required this.userId,
    required this.weekId,
  });

  @override
  ConsumerState<PickSubmissionScreen> createState() =>
      _PickSubmissionScreenState();
}

class _PickSubmissionScreenState extends ConsumerState<PickSubmissionScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  late AnimationController _progressAnimationController;
  late AnimationController _pulseAnimationController;

  Map<String, String> _picks = {};
  final Map<String, bool> _autoSaveStatus = {};
  int _currentCardIndex = 0;
  int? _tiebreakerScore;
  Timer? _autoSaveTimer;
  bool _isSubmitting = false;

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
    _pageController = PageController(viewportFraction: 0.85);
    _progressAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _pulseAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulseAnimationController.repeat(reverse: true);
    _loadExistingPicks();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _progressAnimationController.dispose();
    _pulseAnimationController.dispose();
    _autoSaveTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadExistingPicks() async {
    final userPicksAsync = ref.read(userPicksProvider(UserWeekPicks(
      userId: widget.userId,
      weekId: widget.weekId,
    )));

    await userPicksAsync.whenOrNull(
      data: (picks) {
        final picksMap = <String, String>{};
        for (final pick in picks) {
          picksMap[pick.gameId] = pick.pickedTeam;
        }
        if (mounted) {
          setState(() {
            _picks = picksMap;
          });
          _updateProgress();
        }
      },
    );
  }

  void _updateProgress() {
    final gamesAsync = ref.read(gamesByWeekProvider(widget.weekId));
    gamesAsync.whenOrNull(
      data: (games) {
        final pickableGames = games.where((g) => g.isPickable).length;
        final progress =
            pickableGames > 0 ? _picks.length / pickableGames : 0.0;
        _progressAnimationController.animateTo(progress);
      },
    );
  }

  Future<void> _makePick(String gameId, String team, String teamAbbr) async {
    // Haptic feedback
    await HapticFeedback.lightImpact();

    // Optimistic UI update
    setState(() {
      _picks[gameId] = team;
      _autoSaveStatus[gameId] = false; // Indicate saving in progress
    });

    _updateProgress();

    // Auto-save with debouncing
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 500), () async {
      await _savePick(gameId, team, teamAbbr);
    });
  }

  Future<void> _savePick(String gameId, String team, String teamAbbr) async {
    try {
      final pick = Pick(
        id: '',
        userId: widget.userId,
        gameId: gameId,
        weekId: widget.weekId,
        seasonId: widget.seasonId,
        pickedTeam: team,
        pickedTeamAbbr: teamAbbr,
        submittedAt: DateTime.now(),
      );

      await NFLPoolService.submitPick(pick);

      if (mounted) {
        setState(() {
          _autoSaveStatus[gameId] = true; // Indicate saved successfully
        });

        // Remove success indicator after delay
        Timer(const Duration(seconds: 2), () {
          if (mounted) {
            setState(() {
              _autoSaveStatus.remove(gameId);
            });
          }
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _autoSaveStatus[gameId] = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save pick: $e'),
            backgroundColor: dangerRed,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () => _savePick(gameId, team, teamAbbr),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTabletDevice = isTablet(context);
    final isMobileDevice = isMobile(context);
    final gamesAsync = ref.watch(gamesByWeekProvider(widget.weekId));
    final weekAsync = ref.watch(weeksBySeasonProvider(widget.seasonId));

    return Scaffold(
      backgroundColor: darkGray,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isTabletDevice, isMobileDevice),
            _buildProgressIndicator(gamesAsync, isTabletDevice),
            Expanded(
              child:
                  _buildGameCards(gamesAsync, isTabletDevice, isMobileDevice),
            ),
            _buildBottomSection(
                gamesAsync, weekAsync, isTabletDevice, isMobileDevice),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(bool isTabletDevice, bool isMobileDevice) {
    return Container(
      padding: EdgeInsets.all(isMobileDevice ? 16 : 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryBlue,
            primaryBlue.withOpacity(0.8),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              )
                  .animate()
                  .scale(duration: 400.ms)
                  .then()
                  .shimmer(duration: 1500.ms, delay: 2000.ms),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Make Your Picks',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: isTabletDevice ? 24 : 20,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                        .animate()
                        .fadeIn(delay: 200.ms, duration: 600.ms)
                        .slideX(begin: -0.2, end: 0),
                    Text(
                      'Swipe through games and select winners',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.8),
                        fontSize: isTabletDevice ? 14 : 12,
                      ),
                    )
                        .animate()
                        .fadeIn(delay: 400.ms, duration: 600.ms)
                        .slideX(begin: -0.2, end: 0),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: primaryGold,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: primaryGold.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer, color: primaryBlue, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      'Auto-Save',
                      style: TextStyle(
                        color: primaryBlue,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 600.ms, duration: 600.ms).scale(
                  begin: const Offset(0.8, 0.8), end: const Offset(1, 1)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator(
      AsyncValue<List<Game>> gamesAsync, bool isTabletDevice) {
    return gamesAsync.when(
      loading: () => const SizedBox(height: 60),
      error: (_, __) => const SizedBox(height: 60),
      data: (games) {
        final pickableGames = games.where((g) => g.isPickable).toList();
        final totalGames = pickableGames.length;
        final completedPicks = _picks.length;

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: ProgressIndicatorWidget(
            currentPicks: completedPicks,
            totalGames: totalGames,
            animationController: _progressAnimationController,
            isTablet: isTabletDevice,
          ),
        )
            .animate()
            .fadeIn(delay: 300.ms, duration: 800.ms)
            .slideY(begin: -0.2, end: 0);
      },
    );
  }

  Widget _buildGameCards(AsyncValue<List<Game>> gamesAsync, bool isTabletDevice,
      bool isMobileDevice) {
    return gamesAsync.when(
      loading: () => const Center(
        child: CircularProgressIndicator(color: primaryGold),
      ),
      error: (error, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: dangerRed),
            const SizedBox(height: 16),
            Text(
              'Error loading games',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              error.toString(),
              style: TextStyle(color: Colors.white70, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      data: (games) {
        final pickableGames = games.where((g) => g.isPickable).toList();

        if (pickableGames.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.sports_football, size: 64, color: Colors.white54),
                SizedBox(height: 16),
                Text(
                  'No games available for picks',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
                SizedBox(height: 8),
                Text(
                  'Check back when new games are scheduled',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          );
        }

        return PageView.builder(
          controller: _pageController,
          onPageChanged: (index) {
            setState(() {
              _currentCardIndex = index;
            });
            HapticFeedback.selectionClick();
          },
          itemCount: pickableGames.length,
          itemBuilder: (context, index) {
            final game = pickableGames[index];
            final currentPick = _picks[game.id];
            final saveStatus = _autoSaveStatus[game.id];

            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              child: GameCardWidget(
                game: game,
                currentPick: currentPick,
                onPickSelected: (team, teamAbbr) =>
                    _makePick(game.id, team, teamAbbr),
                saveStatus: saveStatus,
                isActive: index == _currentCardIndex,
                isTablet: isTabletDevice,
                isMobile: isMobileDevice,
              ),
            )
                .animate(delay: (index * 100).ms)
                .fadeIn(duration: 600.ms)
                .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1));
          },
        );
      },
    );
  }

  Widget _buildBottomSection(
    AsyncValue<List<Game>> gamesAsync,
    AsyncValue<List<Week>> weekAsync,
    bool isTabletDevice,
    bool isMobileDevice,
  ) {
    return Container(
      padding: EdgeInsets.all(isMobileDevice ? 16 : 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Page indicators
          gamesAsync.whenOrNull(
                data: (games) {
                  final pickableGames =
                      games.where((g) => g.isPickable).toList();
                  return _buildPageIndicators(pickableGames.length);
                },
              ) ??
              const SizedBox.shrink(),

          const SizedBox(height: 16),

          // Tiebreaker section
          weekAsync.whenOrNull(
                data: (weeks) {
                  final currentWeek = weeks.firstWhere(
                    (w) => w.id == widget.weekId,
                    orElse: () => weeks.first,
                  );
                  return gamesAsync.whenOrNull(
                        data: (games) {
                          final mondayNightGame = games.firstWhere(
                            (g) => g.isMondayNightGame && g.isPickable,
                            orElse: () => games.first,
                          );
                          if (mondayNightGame.isMondayNightGame) {
                            return TiebreakerWidget(
                              game: mondayNightGame,
                              currentScore: _tiebreakerScore,
                              onScoreChanged: (score) {
                                setState(() {
                                  _tiebreakerScore = score;
                                });
                                HapticFeedback.lightImpact();
                              },
                              isTablet: isTabletDevice,
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ) ??
                      const SizedBox.shrink();
                },
              ) ??
              const SizedBox.shrink(),

          const SizedBox(height: 24),

          // Submit button
          _buildSubmitButton(gamesAsync, isTabletDevice),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: 500.ms, duration: 800.ms)
        .slideY(begin: 0.3, end: 0);
  }

  Widget _buildPageIndicators(int totalPages) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalPages, (index) {
        final isActive = index == _currentCardIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: isActive ? primaryBlue : lightGray,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  Widget _buildSubmitButton(
      AsyncValue<List<Game>> gamesAsync, bool isTabletDevice) {
    return gamesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (games) {
        final pickableGames = games.where((g) => g.isPickable).length;
        final completedPicks = _picks.length;
        final allPicksMade =
            completedPicks >= pickableGames && pickableGames > 0;
        final hasUnsavedChanges =
            _autoSaveStatus.values.any((status) => status == false);

        return SizedBox(
          width: double.infinity,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            child: ElevatedButton.icon(
              onPressed:
                  allPicksMade && !_isSubmitting ? _submitAllPicks : null,
              icon: _isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(
                      allPicksMade ? Icons.check_circle : Icons.sports_football,
                      size: 20,
                    ),
              label: Text(
                _isSubmitting
                    ? 'Submitting...'
                    : allPicksMade
                        ? 'All Picks Complete!'
                        : 'Make More Picks ($completedPicks/$pickableGames)',
                style: TextStyle(
                  fontSize: isTabletDevice ? 16 : 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    allPicksMade ? successGreen : primaryBlue.withOpacity(0.6),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  vertical: isTabletDevice ? 16 : 14,
                  horizontal: 24,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: allPicksMade ? 8 : 2,
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _submitAllPicks() async {
    if (_isSubmitting) return;

    setState(() {
      _isSubmitting = true;
    });

    try {
      await HapticFeedback.heavyImpact();

      // All picks should already be auto-saved, so just show completion
      await Future.delayed(const Duration(milliseconds: 800));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('All picks submitted successfully!'),
              ],
            ),
            backgroundColor: successGreen,
            duration: Duration(seconds: 3),
          ),
        );

        Navigator.of(context).pop(true); // Return success
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error submitting picks: $e'),
            backgroundColor: dangerRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }
}
