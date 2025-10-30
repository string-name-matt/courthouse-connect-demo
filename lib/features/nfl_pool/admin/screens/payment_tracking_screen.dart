import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../../utils/utils.dart';
import '../../../../models/nfl_pool/pool_participant_model.dart';
import '../../services/nfl_pool_service.dart';

class PaymentTrackingScreen extends ConsumerStatefulWidget {
  final String seasonId;
  final String userId;

  const PaymentTrackingScreen({
    super.key,
    required this.seasonId,
    required this.userId,
  });

  @override
  ConsumerState<PaymentTrackingScreen> createState() => _PaymentTrackingScreenState();
}

class _PaymentTrackingScreenState extends ConsumerState<PaymentTrackingScreen>
    with TickerProviderStateMixin {
  
  late AnimationController _listAnimationController;
  
  List<PoolParticipant> _participants = [];
  Map<String, PaymentInfo> _paymentInfo = {};
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  
  // Payment configuration
  static const double _entryFee = 50.0;
  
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
    _loadData();
  }

  @override
  void dispose() {
    _listAnimationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final participants = await NFLPoolService.getLeaderboard(widget.seasonId);
      
      // Load payment information (in real app, this would come from a payment service)
      final paymentInfo = <String, PaymentInfo>{};
      for (final participant in participants) {
        paymentInfo[participant.id] = PaymentInfo(
          participantId: participant.id,
          hasPaid: DateTime.now().millisecond % 3 == 0, // Random for demo
          paidAmount: DateTime.now().millisecond % 3 == 0 ? _entryFee : 0,
          paymentDate: DateTime.now().millisecond % 3 == 0 ? DateTime.now().subtract(Duration(days: DateTime.now().millisecond % 30)) : null,
          paymentMethod: DateTime.now().millisecond % 3 == 0 ? (DateTime.now().millisecond % 2 == 0 ? 'Cash' : 'Venmo') : null,
          notes: '',
        );
      }
      
      setState(() {
        _participants = participants;
        _paymentInfo = paymentInfo;
        _isLoading = false;
      });
      _listAnimationController.forward();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Failed to load payment data: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isTabletDevice = isTablet(context);
    final isMobileDevice = isMobile(context);
    
    final filteredParticipants = _participants.where((participant) {
      return participant.displayName.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
    
    final totalCollected = _paymentInfo.values
        .where((payment) => payment.hasPaid)
        .fold(0.0, (sum, payment) => sum + payment.paidAmount);
    
    final totalExpected = _participants.length * _entryFee;
    final outstandingAmount = totalExpected - totalCollected;
    final paidCount = _paymentInfo.values.where((payment) => payment.hasPaid).length;
    
    return Scaffold(
      backgroundColor: lightGray,
      appBar: AppBar(
        backgroundColor: primaryGold,
        foregroundColor: primaryBlue,
        title: const Text('Payment Tracking'),
        actions: [
          IconButton(
            onPressed: () => _showPaymentSummary(),
            icon: const Icon(Icons.summarize),
          ),
          IconButton(
            onPressed: () => _exportPaymentReport(),
            icon: const Icon(Icons.file_download),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildPaymentSummary(totalCollected, totalExpected, outstandingAmount, paidCount, isTabletDevice),
            _buildSearchBar(isMobileDevice),
            Expanded(
              child: _isLoading 
                  ? _buildLoadingState()
                  : _buildPaymentList(filteredParticipants, isTabletDevice),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentSummary(double totalCollected, double totalExpected, double outstanding, int paidCount, bool isTabletDevice) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryGold,
            primaryGold.withOpacity(0.8),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primaryBlue.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.payments,
                  color: primaryBlue,
                  size: isTabletDevice ? 32 : 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payment Tracking',
                      style: TextStyle(
                        color: primaryBlue,
                        fontSize: isTabletDevice ? 24 : 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Track entry fee payments',
                      style: TextStyle(
                        color: primaryBlue.withOpacity(0.8),
                        fontSize: isTabletDevice ? 14 : 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Collected',
                  '\$${totalCollected.toStringAsFixed(0)}',
                  Icons.check_circle,
                  successGreen,
                  isTabletDevice,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  'Outstanding',
                  '\$${outstanding.toStringAsFixed(0)}',
                  Icons.pending,
                  dangerRed,
                  isTabletDevice,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildSummaryCard(
                  'Paid',
                  '$paidCount/${_participants.length}',
                  Icons.people,
                  primaryBlue,
                  isTabletDevice,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String label, String value, IconData icon, Color color, bool isTabletDevice) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: isTabletDevice ? 24 : 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: isTabletDevice ? 18 : 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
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

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(),
    );
  }

  Widget _buildPaymentList(List<PoolParticipant> participants, bool isTabletDevice) {
    if (participants.isEmpty) {
      return const Center(
        child: Text('No participants found'),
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
            final paymentInfo = _paymentInfo[participant.id]!;
            return _buildPaymentCard(participant, paymentInfo, index, isTabletDevice);
          },
        );
      },
    );
  }

  Widget _buildPaymentCard(PoolParticipant participant, PaymentInfo paymentInfo, int index, bool isTabletDevice) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: paymentInfo.hasPaid 
            ? Border.all(color: successGreen.withOpacity(0.3))
            : Border.all(color: dangerRed.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: (paymentInfo.hasPaid ? successGreen : dangerRed).withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Payment status checkbox
              GestureDetector(
                onTap: () => _togglePaymentStatus(participant.id),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: paymentInfo.hasPaid ? successGreen : Colors.transparent,
                    border: Border.all(
                      color: paymentInfo.hasPaid ? successGreen : Colors.grey[400]!,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: paymentInfo.hasPaid 
                      ? const Icon(Icons.check, color: Colors.white, size: 20)
                      : null,
                ),
              ),
              const SizedBox(width: 16),
              
              // Participant info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      participant.displayName,
                      style: TextStyle(
                        fontSize: isTabletDevice ? 18 : 16,
                        fontWeight: FontWeight.bold,
                        color: darkGray,
                      ),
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
              
              // Payment amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${paymentInfo.paidAmount.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: isTabletDevice ? 20 : 18,
                      fontWeight: FontWeight.bold,
                      color: paymentInfo.hasPaid ? successGreen : dangerRed,
                    ),
                  ),
                  Text(
                    'of \$${_entryFee.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              
              // More actions
              PopupMenuButton(
                onSelected: (action) => _handlePaymentAction(action, participant.id),
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit_payment',
                    child: ListTile(
                      leading: Icon(Icons.edit, color: primaryBlue),
                      title: const Text('Edit Payment'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'add_note',
                    child: ListTile(
                      leading: Icon(Icons.note_add, color: warningOrange),
                      title: const Text('Add Note'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: 'send_reminder',
                    child: ListTile(
                      leading: Icon(Icons.mail, color: primaryGold),
                      title: const Text('Send Reminder'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
          
          // Payment details (if paid)
          if (paymentInfo.hasPaid) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: successGreen.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: successGreen, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Paid on ${DateFormat('MMM d, yyyy').format(paymentInfo.paymentDate!)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: successGreen,
                          ),
                        ),
                        if (paymentInfo.paymentMethod != null)
                          Text(
                            'Method: ${paymentInfo.paymentMethod}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[700],
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          
          // Outstanding notice (if not paid)
          if (!paymentInfo.hasPaid) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dangerRed.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.pending, color: dangerRed, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Payment pending - \$${(_entryFee - paymentInfo.paidAmount).toStringAsFixed(0)} outstanding',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: dangerRed,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _sendPaymentReminder(participant),
                    style: TextButton.styleFrom(
                      foregroundColor: dangerRed,
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    ),
                    child: const Text('Remind', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
          
          // Notes (if any)
          if (paymentInfo.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: lightGray.withOpacity(0.5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Note: ${paymentInfo.notes}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[700],
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ],
      ),
    )
        .animate(delay: (index * 100).ms)
        .fadeIn(duration: 600.ms)
        .slideX(begin: 0.2, end: 0);
  }

  Future<void> _togglePaymentStatus(String participantId) async {
    await HapticFeedback.mediumImpact();
    
    setState(() {
      final paymentInfo = _paymentInfo[participantId]!;
      if (paymentInfo.hasPaid) {
        // Mark as unpaid
        _paymentInfo[participantId] = paymentInfo.copyWith(
          hasPaid: false,
          paidAmount: 0,
          paymentDate: null,
          paymentMethod: null,
        );
      } else {
        // Mark as paid
        _paymentInfo[participantId] = paymentInfo.copyWith(
          hasPaid: true,
          paidAmount: _entryFee,
          paymentDate: DateTime.now(),
          paymentMethod: 'Cash',
        );
      }
    });
    
    // In real app, save to database
    _showSuccess('Payment status updated');
  }

  void _handlePaymentAction(String action, String participantId) {
    switch (action) {
      case 'edit_payment':
        _showEditPaymentDialog(participantId);
        break;
      case 'add_note':
        _showAddNoteDialog(participantId);
        break;
      case 'send_reminder':
        final participant = _participants.firstWhere((p) => p.id == participantId);
        _sendPaymentReminder(participant);
        break;
    }
  }

  void _showEditPaymentDialog(String participantId) {
    final participant = _participants.firstWhere((p) => p.id == participantId);
    final paymentInfo = _paymentInfo[participantId]!;
    
    showDialog(
      context: context,
      builder: (context) => EditPaymentDialog(
        participant: participant,
        paymentInfo: paymentInfo,
        entryFee: _entryFee,
        onPaymentUpdated: (updatedPaymentInfo) {
          setState(() {
            _paymentInfo[participantId] = updatedPaymentInfo;
          });
          _showSuccess('Payment information updated');
        },
      ),
    );
  }

  void _showAddNoteDialog(String participantId) {
    final participant = _participants.firstWhere((p) => p.id == participantId);
    final paymentInfo = _paymentInfo[participantId]!;
    
    showDialog(
      context: context,
      builder: (context) => AddNoteDialog(
        participant: participant,
        currentNote: paymentInfo.notes,
        onNoteAdded: (note) {
          setState(() {
            _paymentInfo[participantId] = paymentInfo.copyWith(notes: note);
          });
          _showSuccess('Note added');
        },
      ),
    );
  }

  Future<void> _sendPaymentReminder(PoolParticipant participant) async {
    // In real app, this would send an email/notification
    _showSuccess('Payment reminder sent to ${participant.displayName}');
  }

  void _showPaymentSummary() {
    final totalCollected = _paymentInfo.values
        .where((payment) => payment.hasPaid)
        .fold(0.0, (sum, payment) => sum + payment.paidAmount);
    
    final paidParticipants = _paymentInfo.values.where((payment) => payment.hasPaid).toList();
    final unpaidParticipants = _paymentInfo.values.where((payment) => !payment.hasPaid).toList();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Payment Summary'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Total Participants: ${_participants.length}'),
            Text('Paid: ${paidParticipants.length}'),
            Text('Unpaid: ${unpaidParticipants.length}'),
            const SizedBox(height: 16),
            Text('Total Collected: \$${totalCollected.toStringAsFixed(2)}'),
            Text('Expected Total: \$${(_participants.length * _entryFee).toStringAsFixed(2)}'),
            Text('Outstanding: \$${((_participants.length * _entryFee) - totalCollected).toStringAsFixed(2)}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _exportPaymentReport() async {
    // In real app, this would generate and download a CSV/PDF
    _showSuccess('Payment report exported to downloads');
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

// Data models
class PaymentInfo {
  final String participantId;
  final bool hasPaid;
  final double paidAmount;
  final DateTime? paymentDate;
  final String? paymentMethod;
  final String notes;

  PaymentInfo({
    required this.participantId,
    required this.hasPaid,
    required this.paidAmount,
    this.paymentDate,
    this.paymentMethod,
    required this.notes,
  });

  PaymentInfo copyWith({
    bool? hasPaid,
    double? paidAmount,
    DateTime? paymentDate,
    String? paymentMethod,
    String? notes,
  }) {
    return PaymentInfo(
      participantId: participantId,
      hasPaid: hasPaid ?? this.hasPaid,
      paidAmount: paidAmount ?? this.paidAmount,
      paymentDate: paymentDate ?? this.paymentDate,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      notes: notes ?? this.notes,
    );
  }
}

// Edit Payment Dialog
class EditPaymentDialog extends StatefulWidget {
  final PoolParticipant participant;
  final PaymentInfo paymentInfo;
  final double entryFee;
  final Function(PaymentInfo) onPaymentUpdated;

  const EditPaymentDialog({
    super.key,
    required this.participant,
    required this.paymentInfo,
    required this.entryFee,
    required this.onPaymentUpdated,
  });

  @override
  State<EditPaymentDialog> createState() => _EditPaymentDialogState();
}

class _EditPaymentDialogState extends State<EditPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _amountController;
  late DateTime _selectedDate;
  String _selectedMethod = 'Cash';
  bool _hasPaid = false;

  final List<String> _paymentMethods = ['Cash', 'Venmo', 'PayPal', 'Zelle', 'Check', 'Other'];

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(
      text: widget.paymentInfo.paidAmount.toStringAsFixed(0),
    );
    _selectedDate = widget.paymentInfo.paymentDate ?? DateTime.now();
    _selectedMethod = widget.paymentInfo.paymentMethod ?? 'Cash';
    _hasPaid = widget.paymentInfo.hasPaid;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit Payment - ${widget.participant.displayName}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Has Paid'),
              value: _hasPaid,
              onChanged: (value) {
                setState(() {
                  _hasPaid = value;
                  if (value && _amountController.text.isEmpty) {
                    _amountController.text = widget.entryFee.toStringAsFixed(0);
                  }
                });
              },
            ),
            if (_hasPaid) ...[
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                decoration: const InputDecoration(
                  labelText: 'Amount Paid',
                  prefixText: '\$',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Amount is required';
                  }
                  final amount = double.tryParse(value);
                  if (amount == null || amount < 0) {
                    return 'Please enter a valid amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedMethod,
                decoration: const InputDecoration(
                  labelText: 'Payment Method',
                  border: OutlineInputBorder(),
                ),
                items: _paymentMethods.map((method) {
                  return DropdownMenuItem(
                    value: method,
                    child: Text(method),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedMethod = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text('Payment Date'),
                subtitle: Text(DateFormat('MMM d, yyyy').format(_selectedDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: _selectedDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 365)),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setState(() {
                      _selectedDate = date;
                    });
                  }
                },
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _savePayment,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _savePayment() {
    if (!_formKey.currentState!.validate()) return;

    final updatedPaymentInfo = PaymentInfo(
      participantId: widget.paymentInfo.participantId,
      hasPaid: _hasPaid,
      paidAmount: _hasPaid ? double.parse(_amountController.text) : 0,
      paymentDate: _hasPaid ? _selectedDate : null,
      paymentMethod: _hasPaid ? _selectedMethod : null,
      notes: widget.paymentInfo.notes,
    );

    widget.onPaymentUpdated(updatedPaymentInfo);
    Navigator.of(context).pop();
  }
}

// Add Note Dialog
class AddNoteDialog extends StatefulWidget {
  final PoolParticipant participant;
  final String currentNote;
  final Function(String) onNoteAdded;

  const AddNoteDialog({
    super.key,
    required this.participant,
    required this.currentNote,
    required this.onNoteAdded,
  });

  @override
  State<AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends State<AddNoteDialog> {
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(text: widget.currentNote);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add Note - ${widget.participant.displayName}'),
      content: TextField(
        controller: _noteController,
        decoration: const InputDecoration(
          labelText: 'Note',
          border: OutlineInputBorder(),
        ),
        maxLines: 3,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onNoteAdded(_noteController.text);
            Navigator.of(context).pop();
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}