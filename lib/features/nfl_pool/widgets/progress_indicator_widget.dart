import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ProgressIndicatorWidget extends StatelessWidget {
  final int currentPicks;
  final int totalGames;
  final AnimationController animationController;
  final bool isTablet;

  const ProgressIndicatorWidget({
    super.key,
    required this.currentPicks,
    required this.totalGames,
    required this.animationController,
    this.isTablet = false,
  });

  // Premium colors
  static const Color primaryGold = Color(0xFFFFD700);
  static const Color primaryBlue = Color(0xFF1E3A8A);
  static const Color successGreen = Color(0xFF10B981);
  static const Color lightGray = Color(0xFFF3F4F6);

  @override
  Widget build(BuildContext context) {
    final progress = totalGames > 0 ? currentPicks / totalGames : 0.0;
    final isComplete = currentPicks >= totalGames && totalGames > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            lightGray.withOpacity(0.5),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isComplete ? successGreen.withOpacity(0.3) : primaryBlue.withOpacity(0.2),
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isComplete ? successGreen : primaryBlue).withOpacity(0.1),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pick Progress',
                    style: TextStyle(
                      fontSize: isTablet ? 18 : 16,
                      fontWeight: FontWeight.bold,
                      color: primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isComplete ? 'All picks complete!' : 'Keep going!',
                    style: TextStyle(
                      fontSize: 12,
                      color: isComplete ? successGreen : Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isComplete ? successGreen : primaryGold,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: (isComplete ? successGreen : primaryGold).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isComplete ? Icons.check_circle : Icons.sports_football,
                      color: isComplete ? Colors.white : primaryBlue,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$currentPicks/$totalGames',
                      style: TextStyle(
                        color: isComplete ? Colors.white : primaryBlue,
                        fontSize: isTablet ? 16 : 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              )
                  .animate()
                  .scale(duration: 400.ms, curve: Curves.elasticOut)
                  .then()
                  .shimmer(duration: 1500.ms, delay: 1000.ms),
            ],
          ),
          const SizedBox(height: 16),
          _buildProgressBar(progress, isComplete),
          const SizedBox(height: 12),
          _buildGameDots(),
        ],
      ),
    );
  }

  Widget _buildProgressBar(double progress, bool isComplete) {
    return Container(
      height: 8,
      decoration: BoxDecoration(
        color: lightGray,
        borderRadius: BorderRadius.circular(4),
      ),
      child: AnimatedBuilder(
        animation: animationController,
        builder: (context, child) {
          return FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: animationController.value,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isComplete
                      ? [successGreen, successGreen.withOpacity(0.8)]
                      : [primaryGold, primaryBlue],
                ),
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(
                    color: (isComplete ? successGreen : primaryGold).withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildGameDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        totalGames > 12 ? 12 : totalGames, // Show max 12 dots
        (index) {
          final isPicked = index < currentPicks;
          final isOverflow = totalGames > 12 && index == 11;
          
          if (isOverflow) {
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                '+${totalGames - 11}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600],
                ),
              ),
            );
          }
          
          return AnimatedContainer(
            duration: Duration(milliseconds: 200 + (index * 50)),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: isPicked ? successGreen : lightGray,
              shape: BoxShape.circle,
              boxShadow: isPicked ? [
                BoxShadow(
                  color: successGreen.withOpacity(0.4),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ] : null,
            ),
          )
              .animate(delay: (index * 100).ms)
              .scale(duration: 300.ms, curve: Curves.elasticOut);
        },
      ),
    );
  }
}