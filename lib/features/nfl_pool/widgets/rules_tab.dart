import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class RulesTab extends StatelessWidget {
  final bool isTablet;
  final bool isMobile;

  const RulesTab({
    super.key,
    required this.isTablet,
    required this.isMobile,
  });

  // NFL colors
  static const Color nflBlue = Color(0xFF013369);
  static const Color nflRed = Color(0xFFD50A0A);
  static const Color nflGreen = Color(0xFF00A651);
  static const Color nflGold = Color(0xFFFFB612);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(isMobile ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 24),
            _buildQuickStartCard(),
            const SizedBox(height: 24),
            _buildScoringSection(),
            const SizedBox(height: 24),
            _buildGameplaySection(),
            const SizedBox(height: 24),
            _buildPlayoffSection(),
            const SizedBox(height: 24),
            _buildTipsSection(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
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
            Icons.rule,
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
                'Pool Rules',
                style: TextStyle(
                  fontSize: isTablet ? 22 : 20,
                  fontWeight: FontWeight.bold,
                  color: nflBlue,
                ),
              )
                  .animate()
                  .fadeIn(delay: 200.ms, duration: 600.ms)
                  .slideX(begin: -0.2, end: 0),
              Text(
                'Everything you need to know',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: isTablet ? 14 : 12,
                ),
              )
                  .animate()
                  .fadeIn(delay: 400.ms, duration: 600.ms)
                  .slideX(begin: -0.2, end: 0),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuickStartCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [nflGreen.withOpacity(0.1), nflGreen.withOpacity(0.2)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: nflGreen.withOpacity(0.3)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flash_on, color: nflGreen, size: 24),
              SizedBox(width: 8),
              Text(
                'Quick Start',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            '1. Each week, pick which team will win each game\n'
            '2. Submit your picks before game time\n'
            '3. Earn 1 point for each correct pick\n'
            '4. Check the leaderboard to see how you rank!',
            style: TextStyle(fontSize: 14, height: 1.5),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: 600.ms)
        .scale(begin: const Offset(0.9, 0.9), end: const Offset(1, 1));
  }

  Widget _buildScoringSection() {
    return _buildRuleSection(
      'Scoring System',
      Icons.emoji_events,
      nflGold,
      [
        _buildRuleItem('Regular Season', '1 point per correct pick'),
        _buildRuleItem('Playoffs', '2 points per correct pick'),
        _buildRuleItem('Super Bowl', '10 points per correct pick'),
      ],
      'Points are awarded after games are completed. Ties are broken by total weekly wins.',
    );
  }

  Widget _buildGameplaySection() {
    return _buildRuleSection(
      'How to Play',
      Icons.sports_football,
      nflBlue,
      [
        _buildRuleItem(
            'Pick Deadline', 'Must submit picks before game kickoff'),
        _buildRuleItem(
            'Changing Picks', 'Can change picks anytime before deadline'),
        _buildRuleItem(
            'Missing Games', 'No points awarded for games without picks'),
      ],
      'Make sure to submit your picks early to avoid missing any games!',
    );
  }

  Widget _buildPlayoffSection() {
    return _buildRuleSection(
      'Payouts',
      Icons.attach_money,
      nflRed,
      [
        _buildRuleItem('3rd Place', 'Gets their entry money back'),
        _buildRuleItem('2nd Place', 'Double their entry money'),
        _buildRuleItem('1st Place', 'Gets the rest of the pot'),
      ],
      'The more people who participate, the bigger the payout!',
    );
  }

  Widget _buildTipsSection() {
    return _buildRuleSection(
      'Pro Tips',
      Icons.lightbulb,
      const Color(0xFF9C27B0),
      [
        _buildRuleItem('Research Teams', 'Check injury reports and team news'),
        _buildRuleItem('Home Field Advantage', 'Home teams often have an edge'),
        _buildRuleItem(
            'Weather Conditions', 'Bad weather can affect high-scoring teams'),
        _buildRuleItem(
            'Division Rivals', 'Expect close games between division opponents'),
        _buildRuleItem('Prime Time Games',
            'Thursday and Monday night games can be unpredictable'),
      ],
      'Remember: Any given Sunday, any team can win! 🏈',
    );
  }

  Widget _buildRuleSection(
    String title,
    IconData icon,
    Color color,
    List<Widget> rules,
    String footnote,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3)),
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
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...rules,
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: color, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    footnote,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildRuleItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 6),
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: nflBlue,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialButton(IconData icon, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(icon, color: nflBlue, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
