import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../models/nfl_pool/game_model.dart';

class TiebreakerWidget extends StatefulWidget {
  final Game game;
  final int? currentScore;
  final Function(int? score) onScoreChanged;
  final bool isTablet;

  const TiebreakerWidget({
    super.key,
    required this.game,
    this.currentScore,
    required this.onScoreChanged,
    this.isTablet = false,
  });

  @override
  State<TiebreakerWidget> createState() => _TiebreakerWidgetState();
}

class _TiebreakerWidgetState extends State<TiebreakerWidget>
    with TickerProviderStateMixin {
  
  late TextEditingController _scoreController;
  late AnimationController _pulseController;
  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;
  
  // Premium colors
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color dangerRed = Color(0xFFEF4444);
  static const Color lightGray = Color(0xFFF3F4F6);

  @override
  void initState() {
    super.initState();
    _scoreController = TextEditingController(
      text: widget.currentScore?.toString() ?? '',
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(
      begin: 0,
      end: 8,
    ).animate(CurvedAnimation(
      parent: _shakeController,
      curve: Curves.elasticIn,
    ));
    
    _pulseController.repeat(reverse: true);
  }

  @override
  void dispose() {
    _scoreController.dispose();
    _pulseController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value, 0),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  primaryGold.withOpacity(0.1),
                  warningOrange.withOpacity(0.1),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: primaryGold.withOpacity(0.3),
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: primaryGold.withOpacity(0.1),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildGameInfo(),
                const SizedBox(height: 16),
                _buildScoreInput(),
                const SizedBox(height: 12),
                _buildHelpText(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        AnimatedBuilder(
          animation: _pulseController,
          builder: (context, child) {
            return Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primaryGold.withOpacity(0.2 + (_pulseController.value * 0.1)),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: primaryGold.withOpacity(0.3 + (_pulseController.value * 0.2)),
                    blurRadius: 8 + (_pulseController.value * 4),
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                Icons.emoji_events,
                color: primaryGold,
                size: widget.isTablet ? 28 : 24,
              ),
            );
          },
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tiebreaker',
                style: TextStyle(
                  fontSize: widget.isTablet ? 18 : 16,
                  fontWeight: FontWeight.bold,
                  color: primaryBlue,
                ),
              ),
              Text(
                'Monday Night Football',
                style: TextStyle(
                  fontSize: widget.isTablet ? 14 : 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: warningOrange,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            'BONUS',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGameInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.grey[200]!,
        ),
      ),
      child: Row(
        children: [
          // Away team
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _getTeamColor(widget.game.awayTeamAbbr),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      widget.game.awayTeamAbbr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.game.awayTeam,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          
          // VS indicator
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: primaryBlue,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'VS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          
          // Home team
          Expanded(
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _getTeamColor(widget.game.homeTeamAbbr),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      widget.game.homeTeamAbbr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.game.homeTeam,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScoreInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Predict Total Score',
          style: TextStyle(
            fontSize: widget.isTablet ? 16 : 14,
            fontWeight: FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: widget.currentScore != null ? successGreen : Colors.grey[300]!,
              width: 2,
            ),
            boxShadow: [
              if (widget.currentScore != null)
                BoxShadow(
                  color: successGreen.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
            ],
          ),
          child: TextField(
            controller: _scoreController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            style: TextStyle(
              fontSize: widget.isTablet ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
            textAlign: TextAlign.center,
            decoration: InputDecoration(
              hintText: 'e.g., 42',
              hintStyle: TextStyle(
                color: Colors.grey[400],
                fontWeight: FontWeight.normal,
              ),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                vertical: widget.isTablet ? 16 : 14,
                horizontal: 16,
              ),
              suffixIcon: widget.currentScore != null
                  ? Icon(
                      Icons.check_circle,
                      color: successGreen,
                      size: 20,
                    )
                  : null,
            ),
            onChanged: (value) {
              final score = int.tryParse(value);
              if (score != null && score >= 0 && score <= 999) {
                widget.onScoreChanged(score);
              } else if (value.isEmpty) {
                widget.onScoreChanged(null);
              } else {
                // Invalid input - shake the widget
                _shakeController.forward().then((_) {
                  _shakeController.reverse();
                });
                HapticFeedback.heavyImpact();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHelpText() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: primaryBlue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            color: primaryBlue,
            size: 16,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Used to break ties. Predict the combined score of both teams.',
              style: TextStyle(
                fontSize: widget.isTablet ? 12 : 11,
                color: primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getTeamColor(String teamAbbr) {
    // NFL team colors mapping (same as in GameCardWidget)
    final teamColors = {
      'ARI': const Color(0xFF97233F), // Cardinals
      'ATL': const Color(0xFFA71930), // Falcons
      'BAL': const Color(0xFF241773), // Ravens
      'BUF': const Color(0xFF00338D), // Bills
      'CAR': const Color(0xFF0085CA), // Panthers
      'CHI': const Color(0xFF0B162A), // Bears
      'CIN': const Color(0xFFFB4F14), // Bengals
      'CLE': const Color(0xFF311D00), // Browns
      'DAL': const Color(0xFF003594), // Cowboys
      'DEN': const Color(0xFFFB4F14), // Broncos
      'DET': const Color(0xFF0076B6), // Lions
      'GB': const Color(0xFF203731), // Packers
      'HOU': const Color(0xFF03202F), // Texans
      'IND': const Color(0xFF002C5F), // Colts
      'JAX': const Color(0xFF006778), // Jaguars
      'KC': const Color(0xFFE31837), // Chiefs
      'LV': const Color(0xFF000000), // Raiders
      'LAC': const Color(0xFF0080C6), // Chargers
      'LAR': const Color(0xFF003594), // Rams
      'MIA': const Color(0xFF008E97), // Dolphins
      'MIN': const Color(0xFF4F2683), // Vikings
      'NE': const Color(0xFF002244), // Patriots
      'NO': const Color(0xFFD3BC8D), // Saints
      'NYG': const Color(0xFF0B2265), // Giants
      'NYJ': const Color(0xFF125740), // Jets
      'PHI': const Color(0xFF004C54), // Eagles
      'PIT': const Color(0xFFFFB612), // Steelers
      'SF': const Color(0xFFAA0000), // 49ers
      'SEA': const Color(0xFF002244), // Seahawks
      'TB': const Color(0xFFD50A0A), // Buccaneers
      'TEN': const Color(0xFF0C2340), // Titans
      'WAS': const Color(0xFF773141), // Commanders
    };
    
    return teamColors[teamAbbr] ?? primaryBlue;
  }
}