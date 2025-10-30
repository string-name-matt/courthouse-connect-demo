import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../models/nfl_pool/week_model.dart';
import '../../../../utils/utils.dart';
import '../services/game_schedule_import_service.dart';

class GameScheduleImportScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;

  const GameScheduleImportScreen({
    super.key,
    required this.seasonId,
    required this.userId,
  });

  @override
  ConsumerState<GameScheduleImportScreen> createState() =>
      _GameScheduleImportScreenState();
}

class _GameScheduleImportScreenState
    extends ConsumerState<GameScheduleImportScreen>
    with TickerProviderStateMixin {
  late AnimationController _progressAnimationController;

  int _selectedYear = DateTime.now().year;
  int? _selectedWeek;
  bool _isImporting = false;
  bool _isPreviewMode = false;
  ImportPreview? _currentPreview;
  ImportResult? _lastImportResult;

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
    _progressAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _progressAnimationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTabletDevice = isTablet(context);
    final isMobileDevice = isMobile(context);

    return Scaffold(
      backgroundColor: lightGray,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        title: const Text('Game Schedule Import'),
        actions: [
          IconButton(
            onPressed: () => _showImportInfo(),
            icon: const Icon(Icons.help_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(isMobileDevice ? 16 : 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isTabletDevice),
              const SizedBox(height: 24),
              _buildImportOptions(isTabletDevice),
              const SizedBox(height: 24),
              if (_currentPreview != null) ...[
                _buildPreviewSection(isTabletDevice),
                const SizedBox(height: 24),
              ],
              if (_lastImportResult != null) ...[
                _buildResultsSection(isTabletDevice),
                const SizedBox(height: 24),
              ],
              _buildQuickActions(isTabletDevice),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(bool isTabletDevice) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            successGreen,
            successGreen.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: successGreen.withOpacity(0.3),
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
              Icons.download,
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
                  'Automatic Schedule Import',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTabletDevice ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Import NFL games automatically from ESPN API',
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
              'ESPN API',
              style: TextStyle(
                color: successGreen,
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

  Widget _buildImportOptions(bool isTabletDevice) {
    return Container(
      padding: const EdgeInsets.all(24),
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
            'Import Configuration',
            style: TextStyle(
              fontSize: isTabletDevice ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 20),

          // Year selection
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Season Year',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: darkGray,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          value: _selectedYear,
                          isExpanded: true,
                          onChanged: (year) {
                            setState(() {
                              _selectedYear = year!;
                              _currentPreview = null;
                            });
                          },
                          items: List.generate(5, (index) {
                            final year = DateTime.now().year - 2 + index;
                            return DropdownMenuItem(
                              value: year,
                              child: Text('$year Season'),
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Week (Optional)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: darkGray,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int?>(
                          value: _selectedWeek,
                          isExpanded: true,
                          hint: const Text('All weeks'),
                          onChanged: (week) {
                            setState(() {
                              _selectedWeek = week;
                              _currentPreview = null;
                            });
                          },
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('All weeks'),
                            ),
                            ...List.generate(22, (index) {
                              final week = index + 1;
                              String label = 'Week $week';
                              if (week > 18) {
                                final playoffNames = [
                                  'Wild Card',
                                  'Divisional',
                                  'Conference',
                                  'Super Bowl'
                                ];
                                label = playoffNames[week - 19];
                              }
                              return DropdownMenuItem(
                                value: week,
                                child: Text(label),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Action buttons
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isImporting ? null : _previewImport,
                  icon: _isImporting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Icon(Icons.preview),
                  label: Text(_isImporting ? 'Loading...' : 'Preview'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isImporting ? null : _startImport,
                  icon: const Icon(Icons.download),
                  label: const Text('Import'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: successGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewSection(bool isTabletDevice) {
    final preview = _currentPreview!;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryBlue.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: primaryBlue.withOpacity(0.05),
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
              const Icon(Icons.preview, color: primaryBlue),
              const SizedBox(width: 8),
              Text(
                'Import Preview',
                style: TextStyle(
                  fontSize: isTabletDevice ? 18 : 16,
                  fontWeight: FontWeight.bold,
                  color: primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: lightGray.withOpacity(0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Week ${preview.weekNumber}, ${preview.year}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: successGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${preview.gameCount} games',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Game list
          ...preview.games.take(5).map((game) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: lightGray.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                  border: game.isNationalGame
                      ? Border.all(color: primaryGold.withOpacity(0.5))
                      : null,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${game.awayTeam} @ ${game.homeTeam}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          DateFormat('MMM d').format(game.gameTime),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        Text(
                          DateFormat('h:mm a').format(game.gameTime),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                    if (game.isNationalGame) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: primaryGold,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'PRIME',
                          style: TextStyle(
                            color: primaryBlue,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              )),

          if (preview.games.length > 5) ...[
            const SizedBox(height: 8),
            Text(
              '... and ${preview.games.length - 5} more games',
              style: TextStyle(
                color: Colors.grey[600],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0);
  }

  Widget _buildResultsSection(bool isTabletDevice) {
    final result = _lastImportResult!;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: successGreen.withOpacity(0.2)),
        boxShadow: [
          BoxShadow(
            color: successGreen.withOpacity(0.05),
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
              const Icon(Icons.check_circle, color: successGreen),
              const SizedBox(width: 8),
              Text(
                'Import Complete',
                style: TextStyle(
                  fontSize: isTabletDevice ? 18 : 16,
                  fontWeight: FontWeight.bold,
                  color: successGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildResultCard(
                  'Games Imported',
                  result.gamesImported.toString(),
                  Icons.sports_football,
                  successGreen,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildResultCard(
                  'Weeks Created',
                  result.weeksCreated.toString(),
                  Icons.calendar_today,
                  primaryBlue,
                ),
              ),
            ],
          ),
          if (result.errors > 0) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dangerRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: dangerRed.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning, color: dangerRed, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '${result.errors} errors occurred during import',
                    style: const TextStyle(
                      color: dangerRed,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: lightGray.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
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

  Widget _buildQuickActions(bool isTabletDevice) {
    return Container(
      padding: const EdgeInsets.all(24),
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
            'Quick Actions',
            style: TextStyle(
              fontSize: isTabletDevice ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: primaryBlue,
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: primaryGold.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.sync, color: primaryGold),
            ),
            title: const Text('Update Game Times'),
            subtitle:
                const Text('Refresh existing games with latest ESPN data'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _updateGameTimes(),
          ),
          const Divider(),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: warningOrange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.delete_sweep, color: warningOrange),
            ),
            title: const Text('Clear Week Data'),
            subtitle: const Text('Remove all games and picks for a week'),
            trailing: const Icon(Icons.arrow_forward_ios),
            onTap: () => _clearWeekData(),
          ),
        ],
      ),
    );
  }

  Future<void> _previewImport() async {
    if (_selectedWeek == null) {
      _showError('Please select a specific week for preview');
      return;
    }

    setState(() {
      _isImporting = true;
      _currentPreview = null;
    });

    try {
      final preview = await GameScheduleImportService.previewImport(
        year: _selectedYear,
        weekNumber: _selectedWeek!,
      );

      setState(() {
        _currentPreview = preview;
        _isImporting = false;
      });
    } catch (e) {
      setState(() {
        _isImporting = false;
      });
      _showError('Failed to preview import: $e');
    }
  }

  Future<void> _startImport() async {
    setState(() {
      _isImporting = true;
      _lastImportResult = null;
    });

    try {
      ImportResult result;

      if (_selectedWeek != null) {
        // Import specific week
        result = await GameScheduleImportService.importWeekSchedule(
          seasonId: widget.seasonId,
          year: _selectedYear,
          weekNumber: _selectedWeek!,
          weekType: _getWeekType(_selectedWeek!),
        );
      } else {
        // Import entire season
        result = await GameScheduleImportService.importSeasonSchedule(
          seasonId: widget.seasonId,
          year: _selectedYear,
        );
      }

      setState(() {
        _lastImportResult = result;
        _isImporting = false;
        _currentPreview = null;
      });

      _showSuccess('Import completed successfully!');
    } catch (e) {
      setState(() {
        _isImporting = false;
      });
      _showError('Import failed: $e');
    }
  }

  Future<void> _updateGameTimes() async {
    // Implementation for updating game times
    _showInfo('Game time update feature coming soon');
  }

  Future<void> _clearWeekData() async {
    // Implementation for clearing week data
    _showInfo('Clear week data feature coming soon');
  }

  WeekType _getWeekType(int weekNumber) {
    if (weekNumber <= 18) return WeekType.regular;
    if (weekNumber == 19) return WeekType.wildcard;
    if (weekNumber == 20) return WeekType.divisional;
    if (weekNumber == 21) return WeekType.conference;
    return WeekType.superbowl;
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

  void _showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: primaryBlue,
      ),
    );
  }

  void _showImportInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Game Schedule Import'),
        content: const Text(
          'This tool automatically imports NFL game schedules from ESPN\'s API. '
          'You can import an entire season or individual weeks. '
          'Use Preview to see what will be imported before running the actual import.',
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
