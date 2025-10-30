import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../models/nfl_pool/pool_participant_model.dart';
import '../../../../utils/utils.dart';
import '../../services/nfl_pool_service.dart';
import '../../services/user_management_service.dart';

class ParticipantManagementScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;

  const ParticipantManagementScreen({
    super.key,
    required this.seasonId,
    required this.userId,
  });

  @override
  ConsumerState<ParticipantManagementScreen> createState() =>
      _ParticipantManagementScreenState();
}

class _ParticipantManagementScreenState
    extends ConsumerState<ParticipantManagementScreen>
    with TickerProviderStateMixin {
  late AnimationController _listAnimationController;

  List<PoolParticipant> _participants = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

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
    _listAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _loadParticipants();
  }

  @override
  void dispose() {
    _listAnimationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadParticipants() async {
    try {
      final participants = await NFLPoolService.getLeaderboard(widget.seasonId);
      setState(() {
        _participants = participants;
        _isLoading = false;
      });
      _listAnimationController.forward();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Failed to load participants: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTabletDevice = isTablet(context);
    final isMobileDevice = isMobile(context);

    final filteredParticipants = _participants.where((participant) {
      return participant.displayName
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          participant.email.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      backgroundColor: lightGray,
      appBar: AppBar(
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
        title: const Text('Participant Management'),
        actions: [
          IconButton(
            onPressed: () => _showAddParticipantDialog(),
            icon: const Icon(Icons.person_add),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(isTabletDevice),
            _buildSearchBar(isMobileDevice),
            _buildStatsRow(isTabletDevice),
            Expanded(
              child: _isLoading
                  ? _buildLoadingState()
                  : _buildParticipantsList(
                      filteredParticipants, isTabletDevice),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'participant_management_fab',
        onPressed: () => _showAddParticipantDialog(),
        backgroundColor: primaryGold,
        foregroundColor: primaryBlue,
        child: const Icon(Icons.add),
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
            primaryBlue,
            primaryBlue.withOpacity(0.8),
          ],
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: primaryGold.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.people,
              color: primaryGold,
              size: isTabletDevice ? 32 : 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Manage Participants',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: isTabletDevice ? 24 : 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Add, remove, and manage pool participants',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: isTabletDevice ? 14 : 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(bool isMobileDevice) {
    return Container(
      padding: EdgeInsets.all(isMobileDevice ? 16 : 24),
      color: Colors.white,
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search participants...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                  },
                  icon: const Icon(Icons.clear),
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: primaryBlue),
          ),
        ),
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
      ),
    );
  }

  Widget _buildStatsRow(bool isTabletDevice) {
    final totalParticipants = _participants.length;
    final activeParticipants = _participants.where((p) => p.isActive).length;
    final inactiveParticipants = totalParticipants - activeParticipants;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Total',
              totalParticipants.toString(),
              primaryBlue,
              isTabletDevice,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              'Active',
              activeParticipants.toString(),
              successGreen,
              isTabletDevice,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _buildStatCard(
              'Inactive',
              inactiveParticipants.toString(),
              warningOrange,
              isTabletDevice,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, Color color, bool isTabletDevice) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: isTabletDevice ? 24 : 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildParticipantsList(
      List<PoolParticipant> participants, bool isTabletDevice) {
    if (participants.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No participants match your search'
                  : 'No participants yet',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _searchQuery.isNotEmpty
                  ? 'Try adjusting your search terms'
                  : 'Add participants to get started',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
            if (_searchQuery.isEmpty) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _showAddParticipantDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add First Participant'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryGold,
                  foregroundColor: primaryBlue,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return AnimatedBuilder(
      animation: _listAnimationController,
      builder: (context, child) {
        return ListView.builder(
          padding: const EdgeInsets.all(24),
          itemCount: participants.length,
          itemBuilder: (context, index) {
            final participant = participants[index];
            return _buildParticipantCard(participant, index, isTabletDevice);
          },
        );
      },
    );
  }

  Widget _buildParticipantCard(
      PoolParticipant participant, int index, bool isTabletDevice) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: !participant.isActive
            ? Border.all(color: warningOrange.withOpacity(0.3))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Rank badge
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _getRankColor(participant.currentRank),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '#${participant.currentRank}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Participant info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            participant.displayName,
                            style: TextStyle(
                              fontSize: isTabletDevice ? 18 : 16,
                              fontWeight: FontWeight.bold,
                              color: participant.isActive
                                  ? darkGray
                                  : Colors.grey[500],
                            ),
                          ),
                        ),
                        if (!participant.isActive)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: warningOrange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'INACTIVE',
                              style: TextStyle(
                                color: warningOrange,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      participant.email,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),

              // Score
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    participant.totalScore.toString(),
                    style: TextStyle(
                      fontSize: isTabletDevice ? 24 : 20,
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
              ),

              // Actions menu
              PopupMenuButton<String>(
                onSelected: (String action) =>
                    _handleParticipantAction(action, participant),
                itemBuilder: (context) => <PopupMenuEntry<String>>[
                  const PopupMenuItem<String>(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit, color: primaryBlue),
                      title: Text('Edit'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: participant.isActive ? 'deactivate' : 'activate',
                    child: ListTile(
                      leading: Icon(
                        participant.isActive ? Icons.person_off : Icons.person,
                        color:
                            participant.isActive ? warningOrange : successGreen,
                      ),
                      title: Text(
                          participant.isActive ? 'Deactivate' : 'Activate'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete, color: dangerRed),
                      title: Text('Delete', style: TextStyle(color: dangerRed)),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Weekly stats
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: lightGray.withOpacity(0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem(
                    'Weekly Wins', participant.weeklyWins.toString()),
                _buildStatItem(
                    'Best Week', _getBestWeekScore(participant).toString()),
                _buildStatItem('Avg/Week',
                    _getAverageScore(participant).toStringAsFixed(1)),
              ],
            ),
          ),
        ],
      ),
    )
        .animate(delay: (index * 100).ms)
        .fadeIn(duration: 600.ms)
        .slideX(begin: 0.2, end: 0);
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: primaryBlue,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Color _getRankColor(int rank) {
    if (rank == 1) return primaryGold;
    if (rank <= 3) return successGreen;
    if (rank <= 5) return primaryBlue;
    return Colors.grey[600]!;
  }

  int _getBestWeekScore(PoolParticipant participant) {
    if (participant.weeklyScores.isEmpty) return 0;
    return participant.weeklyScores.values.reduce((a, b) => a > b ? a : b);
  }

  double _getAverageScore(PoolParticipant participant) {
    if (participant.weeklyScores.isEmpty) return 0.0;
    final total =
        participant.weeklyScores.values.fold(0, (sum, score) => sum + score);
    return total / participant.weeklyScores.length;
  }

  void _handleParticipantAction(String action, PoolParticipant participant) {
    switch (action) {
      case 'edit':
        _showEditParticipantDialog(participant);
        break;
      case 'activate':
      case 'deactivate':
        _toggleParticipantStatus(participant);
        break;
      case 'delete':
        _confirmDeleteParticipant(participant);
        break;
    }
  }

  void _showAddParticipantDialog() {
    showDialog(
      context: context,
      builder: (context) => AddParticipantDialog(
        seasonId: widget.seasonId,
        onParticipantAdded: () {
          _loadParticipants();
        },
      ),
    );
  }

  void _showEditParticipantDialog(PoolParticipant participant) {
    showDialog(
      context: context,
      builder: (context) => EditParticipantDialog(
        participant: participant,
        onParticipantUpdated: () {
          _loadParticipants();
        },
      ),
    );
  }

  Future<void> _toggleParticipantStatus(PoolParticipant participant) async {
    try {
      final newStatus = !participant.isActive;
      
      // Update participant status in the pool
      await NFLPoolService.updateParticipantStatus(participant.id, newStatus);
      
      // Update user flag based on new status
      if (newStatus) {
        await UserManagementService.flagUserAsNFLParticipant(participant.userId);
      } else {
        await UserManagementService.unflagUserAsNFLParticipant(participant.userId);
      }
      
      _showSuccess(
          '${participant.displayName} ${participant.isActive ? 'deactivated' : 'activated'}');
      _loadParticipants();
    } catch (e) {
      _showError('Failed to update participant status: $e');
    }
  }

  void _confirmDeleteParticipant(PoolParticipant participant) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Participant'),
        content: Text(
          'Are you sure you want to delete ${participant.displayName}? '
          'This will remove all their picks and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteParticipant(participant);
            },
            style: TextButton.styleFrom(foregroundColor: dangerRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteParticipant(PoolParticipant participant) async {
    try {
      // Delete participant from pool
      await NFLPoolService.deleteParticipant(participant.id);
      
      // Unflag user as NFL pool participant (optional cleanup)
      await UserManagementService.unflagUserAsNFLParticipant(participant.userId);
      
      _showSuccess('${participant.displayName} deleted');
      _loadParticipants();
    } catch (e) {
      _showError('Failed to delete participant: $e');
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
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
            Icon(Icons.error, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: dangerRed,
      ),
    );
  }
}

// Add Participant Dialog
class AddParticipantDialog extends StatefulWidget {
  final String seasonId;
  final VoidCallback onParticipantAdded;

  const AddParticipantDialog({
    super.key,
    required this.seasonId,
    required this.onParticipantAdded,
  });

  @override
  State<AddParticipantDialog> createState() => _AddParticipantDialogState();
}

class _AddParticipantDialogState extends State<AddParticipantDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Participant'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
                helperText: 'Optional - will use name from user account if empty',
                helperMaxLines: 2,
              ),
              validator: (value) {
                // Name is now optional since we can get it from user account
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                border: OutlineInputBorder(),
                helperText: 'Email must match an existing authorized user',
                helperMaxLines: 2,
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required';
                }
                if (!value.contains('@')) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _addParticipant,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add'),
        ),
      ],
    );
  }

  Future<void> _addParticipant() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final email = _emailController.text.trim();
      final displayName = _nameController.text.trim();

      // Find the user by email in authorized_users collection
      final userRecord = await UserManagementService.findUserByEmail(email);
      
      if (userRecord == null) {
        throw Exception('User with email "$email" not found in the system. Please ensure they are an authorized user first.');
      }

      final userData = userRecord['data'] as Map<String, dynamic>;
      final userId = userRecord['id'] as String;

      // Use the actual user data from the system
      final participant = PoolParticipant(
        id: '',
        userId: userId,
        seasonId: widget.seasonId,
        displayName: displayName.isNotEmpty ? displayName : '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'.trim(),
        email: email,
        totalScore: 0,
        weeklyScores: {},
        weeklyWins: 0,
        currentRank: 1,
        isActive: true,
        joinedAt: DateTime.now(),
        lastPickSubmission: null,
      );

      await NFLPoolService.joinPool(participant);
      
      // Flag the user as an NFL pool participant (optional optimization)
      await UserManagementService.flagUserAsNFLParticipant(userId);

      widget.onParticipantAdded();
      if (mounted) {
        Navigator.of(context).pop();
        
        // Show success message with user's actual name
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully added ${participant.displayName} to the NFL pool!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add participant: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    setState(() {
      _isLoading = false;
    });
  }
}

// Edit Participant Dialog
class EditParticipantDialog extends StatefulWidget {
  final PoolParticipant participant;
  final VoidCallback onParticipantUpdated;

  const EditParticipantDialog({
    super.key,
    required this.participant,
    required this.onParticipantUpdated,
  });

  @override
  State<EditParticipantDialog> createState() => _EditParticipantDialogState();
}

class _EditParticipantDialogState extends State<EditParticipantDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.participant.displayName);
    _emailController = TextEditingController(text: widget.participant.email);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Participant'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required';
                }
                if (!value.contains('@')) {
                  return 'Please enter a valid email';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _updateParticipant,
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Update'),
        ),
      ],
    );
  }

  Future<void> _updateParticipant() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Implementation would update participant
      widget.onParticipantUpdated();
      Navigator.of(context).pop();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update participant: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() {
      _isLoading = false;
    });
  }
}
