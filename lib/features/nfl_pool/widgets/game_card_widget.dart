import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../models/nfl_pool/game_model.dart';

class GameCardWidget extends StatefulWidget {
  final Game game;
  final String? currentPick;
  final Function(String team, String teamAbbr) onPickSelected;
  final bool? saveStatus;
  final bool isActive;
  final bool isTablet;
  final bool isMobile;

  const GameCardWidget({
    super.key,
    required this.game,
    this.currentPick,
    required this.onPickSelected,
    this.saveStatus,
    this.isActive = false,
    this.isTablet = false,
    this.isMobile = true,
  });

  @override
  State<GameCardWidget> createState() => _GameCardWidgetState();
}

class _GameCardWidgetState extends State<GameCardWidget>
    with TickerProviderStateMixin {
  
  late AnimationController _scaleController;
  late AnimationController _glowController;
  
  // Premium colors
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color successGreen = Color(0xFF10B981);
  static const Color warningOrange = Color(0xFFF59E0B);
  static const Color darkGray = Color(0xFF1F2937);
  static const Color lightGray = Color(0xFFF3F4F6);

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _glowController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    
    if (widget.currentPick != null) {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(GameCardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.currentPick != null && oldWidget.currentPick == null) {
      _glowController.repeat(reverse: true);
    } else if (widget.currentPick == null && oldWidget.currentPick != null) {
      _glowController.stop();
      _glowController.reset();
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cardHeight = widget.isTablet ? 500.0 : 400.0;
    
    return AnimatedBuilder(
      animation: _scaleController,
      builder: (context, child) {
        return Transform.scale(
          scale: widget.isActive ? 1.0 : 0.9,
          child: AnimatedBuilder(
            animation: _glowController,
            builder: (context, child) {
              return Container(
                height: cardHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    if (widget.currentPick != null)
                      BoxShadow(
                        color: successGreen.withOpacity(0.3 + (_glowController.value * 0.2)),
                        blurRadius: 16 + (_glowController.value * 8),
                        offset: const Offset(0, 4),
                      ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 16,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      _buildGradientBackground(),
                      _buildGameInfo(),
                      _buildTeamSelectors(),
                      _buildSaveStatusIndicator(),
                      if (widget.currentPick != null) _buildSelectedOverlay(),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildGradientBackground() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            lightGray.withOpacity(0.5),
            Colors.white,
          ],
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
    );
  }

  Widget _buildGameInfo() {
    return Positioned(
      top: 24,
      left: 24,
      right: 24,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: primaryBlue,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  _formatGameTime(widget.game.gameTime),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (widget.game.isMondayNightGame || widget.game.isThursdayNightGame)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: primaryGold,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    widget.game.isMondayNightGame ? 'MNF' : 'TNF',
                    style: TextStyle(
                      color: primaryBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'SELECT WINNER',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamSelectors() {
    return Positioned(
      top: 120,
      left: 24,
      right: 24,
      bottom: 80,
      child: Column(
        children: [
          Expanded(
            child: _buildTeamOption(
              widget.game.awayTeam,
              widget.game.awayTeamAbbr,
              true,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'VS',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _buildTeamOption(
              widget.game.homeTeam,
              widget.game.homeTeamAbbr,
              false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamOption(String teamName, String teamAbbr, bool isAway) {
    final isSelected = widget.currentPick == teamName;
    
    return GestureDetector(
      onTap: () async {
        await HapticFeedback.mediumImpact();
        _scaleController.forward().then((_) {
          _scaleController.reverse();
        });
        widget.onPickSelected(teamName, teamAbbr);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isSelected ? successGreen.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? successGreen : Colors.grey[300]!,
            width: isSelected ? 3 : 2,
          ),
          boxShadow: isSelected ? [
            BoxShadow(
              color: successGreen.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ] : null,
        ),
        child: Row(
          children: [
            // Team logo placeholder
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: _getTeamColor(teamAbbr),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: _getTeamColor(teamAbbr).withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  teamAbbr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    teamName,
                    style: TextStyle(
                      fontSize: widget.isTablet ? 18 : 16,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? successGreen : darkGray,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isAway ? 'Away' : 'Home',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: successGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 20,
                ),
              )
                  .animate()
                  .scale(duration: 400.ms, curve: Curves.elasticOut)
                  .then()
                  .shimmer(duration: 1000.ms),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveStatusIndicator() {
    if (widget.saveStatus == null) return const SizedBox.shrink();
    
    return Positioned(
      top: 16,
      right: 16,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: widget.saveStatus == true ? successGreen : warningOrange,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: (widget.saveStatus == true ? successGreen : warningOrange)
                  .withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          widget.saveStatus == true ? Icons.cloud_done : Icons.cloud_sync,
          color: Colors.white,
          size: 16,
        ),
      ),
    )
        .animate()
        .scale(duration: 400.ms, curve: Curves.elasticOut)
        .then()
        .fadeIn(duration: 300.ms);
  }

  Widget _buildSelectedOverlay() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: successGreen,
            width: 3,
          ),
        ),
      ),
    );
  }

  Color _getTeamColor(String teamAbbr) {
    // NFL team colors mapping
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

  String _formatGameTime(DateTime gameTime) {
    final now = DateTime.now();
    final difference = gameTime.difference(now);
    
    if (difference.isNegative) {
      return 'LIVE';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ${difference.inHours % 24}h';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ${difference.inMinutes % 60}m';
    } else {
      return '${difference.inMinutes}m';
    }
  }
}