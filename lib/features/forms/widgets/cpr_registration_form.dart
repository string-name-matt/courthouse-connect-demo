/// CPR Class Registration Form with Authorize.net Payment Integration
///
/// This form handles the complete CPR class registration flow including:
/// - Class selection (In-Person or Online Renewal)
/// - Payment processing via Authorize.net
/// - Registration confirmation and Firestore storage
///
/// PAYMENT STATUS: ✅ LIVE MODE - Using AuthorizeNetService for real payments
///
/// Setup instructions can be found in AUTHORIZENET_SETUP.md
///
/// TEST CARDS (Authorize.net Sandbox):
/// - Visa: 4111111111111111 → Success
/// - Mastercard: 5424000000000015 → Success
/// - Amex: 370000000000002 → Success
/// - Decline: 4000000000000002 → Card Declined
///
/// For production testing, use a real card with a small amount.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/cpr_class_model.dart';
import '../../../services/payment/authorizenet_service.dart';
import '../../../services/payment/payment_models.dart';
import '../../../services/trello_service.dart';
import '../../../utils/utils.dart';
import '../../authentication/providers/user_provider.dart';

class CPRRegistrationForm extends ConsumerStatefulWidget {
  const CPRRegistrationForm({Key? key}) : super(key: key);

  @override
  ConsumerState<CPRRegistrationForm> createState() =>
      _CPRRegistrationFormState();
}

class _CPRRegistrationFormState extends ConsumerState<CPRRegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _paymentFormKey = GlobalKey<FormState>();
  String? _selectedCourseType;
  CPRClass? _selectedClass;
  bool _isLoading = false;
  int _currentStep = 0; // 0 = class selection, 1 = payment

  // Payment form fields
  final _cardNumberController = TextEditingController();
  final _cardHolderController = TextEditingController();
  final _cvvController = TextEditingController();
  final _streetAddressController = TextEditingController();
  final _addressLine2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _zipController = TextEditingController();
  String? _selectedMonth;
  String? _selectedYear;
  String? _selectedState;
  bool _noShowFeeAcknowledged = false;

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardHolderController.dispose();
    _cvvController.dispose();
    _streetAddressController.dispose();
    _addressLine2Controller.dispose();
    _cityController.dispose();
    _zipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMobileDevice = isMobile(context);
    final userData = ref.watch(userDataProvider).value;

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.red[700],
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.health_and_safety,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'CPR Class Registration',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Step Indicator
                    Row(
                      children: [
                        _buildStepIndicator(
                          step: 1,
                          label: 'Class Selection',
                          isActive: _currentStep == 0,
                          isCompleted: _currentStep > 0,
                        ),
                        Expanded(
                          child: Container(
                            height: 2,
                            color: _currentStep > 0
                                ? Colors.white
                                : Colors.white.withOpacity(0.3),
                          ),
                        ),
                        _buildStepIndicator(
                          step: 2,
                          label: 'Payment',
                          isActive: _currentStep == 1,
                          isCompleted: false,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Form Content
              Expanded(
                child: Form(
                  key: _currentStep == 0 ? _formKey : _paymentFormKey,
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(24),
                    children: [
                      if (_currentStep == 0) ...[
                        // Step 1: Class Selection
                        _buildUserInfoSection(userData),
                        const SizedBox(height: 24),
                        _buildCourseTypeSection(),
                        const SizedBox(height: 24),
                        if (_selectedCourseType != null) ...[
                          _buildClassSelectionSection(),
                          const SizedBox(height: 24),
                        ],
                        if (_selectedClass != null) ...[_buildCostDisplay()],
                      ] else ...[
                        // Step 2: Payment
                        _buildPaymentSection(userData),
                      ],
                    ],
                  ),
                ),
              ),

              // Action Buttons
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  border: Border(top: BorderSide(color: Colors.grey[300]!)),
                ),
                child: Row(
                  children: [
                    if (_currentStep == 1) ...[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _isLoading
                              ? null
                              : () {
                                  setState(() {
                                    _currentStep = 0;
                                    _noShowFeeAcknowledged =
                                        false; // Reset checkbox
                                  });
                                },
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('Back'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ] else ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _isLoading
                              ? null
                              : () => Navigator.pop(context),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading
                            ? null
                            : _currentStep == 0
                            ? (_selectedClass != null
                                  ? () {
                                      if (_formKey.currentState!.validate()) {
                                        setState(() {
                                          _currentStep = 1;
                                        });
                                      }
                                    }
                                  : null)
                            : _submitRegistration,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _currentStep == 0
                                    ? 'Continue to Payment'
                                    : 'Complete Registration',
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepIndicator({
    required int step,
    required String label,
    required bool isActive,
    required bool isCompleted,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isCompleted || isActive
                ? Colors.white
                : Colors.white.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, color: Colors.red, size: 18)
                : Text(
                    '$step',
                    style: TextStyle(
                      color: isActive ? Colors.red[700] : Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  Widget _buildUserInfoSection(userData) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.person, color: Colors.blue[700]),
              const SizedBox(width: 8),
              Text(
                'Your Information',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[900],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            'Name',
            '${userData?.firstName ?? ''} ${userData?.lastName ?? ''}',
          ),
          _buildInfoRow('Email', userData?.email ?? ''),
          _buildInfoRow('Phone', userData?.phone ?? 'Not provided'),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  Widget _buildCourseTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'CPR Course Type',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _selectedCourseType,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            prefixIcon: const Icon(Icons.category),
            hintText: 'Select course type',
            filled: true,
            fillColor: Colors.grey[50],
          ),
          items: const [
            DropdownMenuItem(
              value: 'in-person',
              child: Text('In-Person Class'),
            ),
            DropdownMenuItem(
              value: 'online-renewal',
              child: Text('Online (Renewal Only)'),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedCourseType = value;
              _selectedClass = null; // Reset class selection
            });
          },
          validator: (value) {
            if (value == null) return 'Please select a course type';
            return null;
          },
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.orange[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange[200]!),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: Colors.orange[800], size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: SelectableText(
                  _selectedCourseType == 'in-person'
                      ? 'In Person Class required for those who have not taken a CPR Class before. This will be located at our Lancaster Courthouse location.'
                      : _selectedCourseType == 'online-renewal'
                      ? 'Online class is for those wishing to renew their certification and will be a combination of online course work and a Zoom skills check. Skill Checks are held at our corporate office- 451 Division St NE Salem, OR 97301.'
                      : 'Please select a course type to see more details.  ',
                  style: TextStyle(fontSize: 13, color: Colors.orange[900]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildClassSelectionSection() {
    final firestore = FirebaseFirestore.instance;
    final now = DateTime.now();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Class Date & Time',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        StreamBuilder<QuerySnapshot>(
          stream: firestore
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('cpr_classes')
              .where('courseType', isEqualTo: _selectedCourseType)
              .where('isActive', isEqualTo: true)
              .orderBy('classDate', descending: false)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text(
                    'No classes available for this course type.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              );
            }

            final classes = snapshot.data!.docs
                .map((doc) => CPRClass.fromFirestore(doc))
                .where(
                  (cprClass) =>
                      cprClass.classDate.isAfter(now) && !cprClass.isFull,
                )
                .toList();

            if (classes.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Text(
                    'No upcoming classes available. Please check back later.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
              );
            }

            return Column(
              children: classes.map((cprClass) {
                final isSelected = _selectedClass?.id == cprClass.id;
                final spotsLeft =
                    cprClass.maxCapacity - cprClass.currentEnrollment;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedClass = cprClass;
                    });
                  },
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.red[50] : Colors.white,
                      border: Border.all(
                        color: isSelected
                            ? Colors.red[700]!
                            : Colors.grey[300]!,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Radio<String>(
                          value: cprClass.id,
                          groupValue: _selectedClass?.id,
                          onChanged: (value) {
                            setState(() {
                              _selectedClass = cprClass;
                            });
                          },
                          activeColor: Colors.red[700],
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat(
                                  'EEEE, MMMM d, y',
                                ).format(cprClass.classDate),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              if (cprClass.timeSlot != null) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.access_time,
                                      size: 16,
                                      color: Colors.grey[600],
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      cprClass.timeSlot!,
                                      style: TextStyle(color: Colors.grey[700]),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.people,
                                    size: 16,
                                    color: Colors.grey[600],
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$spotsLeft spot${spotsLeft != 1 ? 's' : ''} left',
                                    style: TextStyle(
                                      color: spotsLeft <= 3
                                          ? Colors.orange[700]
                                          : Colors.grey[700],
                                      fontWeight: spotsLeft <= 3
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '\$${cprClass.price.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildCostDisplay() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.green[200]!, width: 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.attach_money, color: Colors.green[800]),
              const SizedBox(width: 8),
              const Text(
                'Total Cost:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Text(
            '\$${_selectedClass?.price.toStringAsFixed(2) ?? '0.00'}',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.green[800],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSection(userData) {
    // Generate month/year options
    final months = List.generate(12, (i) => (i + 1).toString().padLeft(2, '0'));
    final currentYear = DateTime.now().year;
    final years = List.generate(15, (i) => (currentYear + i).toString());

    // US States
    final states = [
      'Oregon',
      'California',
      'Washington',
      'Nevada',
      'Idaho',
      'Arizona',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Order Summary
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue[200]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.receipt, color: Colors.blue[700]),
                  const SizedBox(width: 8),
                  Text(
                    'Order Summary',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[900],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildInfoRow(
                'Class Date',
                DateFormat('MMMM d, y').format(_selectedClass!.classDate),
              ),
              if (_selectedClass!.timeSlot != null)
                _buildInfoRow('Time', _selectedClass!.timeSlot!),
              _buildInfoRow(
                'Type',
                _selectedClass!.courseType == 'in-person'
                    ? 'In-Person'
                    : 'Online (Renewal)',
              ),
              const Divider(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '\$${_selectedClass!.price.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // No-Show Fee Warning (Online Renewal Only)
        if (_selectedClass!.courseType == 'online-renewal') ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red[300]!, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning, color: Colors.red[700], size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'IMPORTANT: NO-SHOW POLICY',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.red[900],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'THERE WILL BE A \$15 NO-SHOW FEE IF YOU DON\'T SHOW UP TO YOUR SKILLS CHECK!',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.red[900],
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () {
                    setState(() {
                      _noShowFeeAcknowledged = !_noShowFeeAcknowledged;
                    });
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Checkbox(
                        value: _noShowFeeAcknowledged,
                        onChanged: (value) {
                          setState(() {
                            _noShowFeeAcknowledged = value ?? false;
                          });
                        },
                        activeColor: Colors.red[700],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Text(
                            'Yes, I understand and agree to the \$15 no-show fee policy',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.red[900],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],

        // Payment Form
        const Text(
          'Credit Card *',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Card Number
        TextFormField(
          controller: _cardNumberController,
          decoration: const InputDecoration(
            labelText: 'Card Number',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.credit_card),
            hintText: '1234 5678 9012 3456',
            filled: true,
            fillColor: Colors.white,
          ),
          keyboardType: TextInputType.number,
          validator: (value) {
            if (value == null || value.isEmpty)
              return 'Card number is required';
            final cleaned = value.replaceAll(' ', '');
            if (cleaned.length < 13 || cleaned.length > 19) {
              return 'Invalid card number';
            }
            return null;
          },
        ),

        const SizedBox(height: 16),

        // Expiration and CVV Row
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Expiration Month
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedMonth,
                decoration: const InputDecoration(
                  labelText: 'Month',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: months.map((month) {
                  return DropdownMenuItem(value: month, child: Text(month));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedMonth = value;
                  });
                },
                validator: (value) {
                  if (value == null) return 'Required';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),

            // Expiration Year
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedYear,
                decoration: const InputDecoration(
                  labelText: 'Year',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: years.map((year) {
                  return DropdownMenuItem(value: year, child: Text(year));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedYear = value;
                  });
                },
                validator: (value) {
                  if (value == null) return 'Required';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),

            // CVV
            Expanded(
              child: TextFormField(
                controller: _cvvController,
                decoration: const InputDecoration(
                  labelText: 'CVV',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.lock, size: 18),
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  if (value.length < 3 || value.length > 4) {
                    return 'Invalid';
                  }
                  return null;
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),

        // Cardholder Name
        TextFormField(
          controller: _cardHolderController,
          decoration: const InputDecoration(
            labelText: 'Cardholder Name',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.person),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Name is required';
            return null;
          },
        ),

        const SizedBox(height: 24),

        // Billing Address
        const Text(
          'Address *',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Street Address
        TextFormField(
          controller: _streetAddressController,
          decoration: const InputDecoration(
            labelText: 'Street Address',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'Address is required';
            return null;
          },
        ),

        const SizedBox(height: 16),

        // Address Line 2
        TextFormField(
          controller: _addressLine2Controller,
          decoration: const InputDecoration(
            labelText: 'Address Line 2 (Optional)',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
        ),

        const SizedBox(height: 16),

        // City
        TextFormField(
          controller: _cityController,
          decoration: const InputDecoration(
            labelText: 'City',
            border: OutlineInputBorder(),
            filled: true,
            fillColor: Colors.white,
          ),
          validator: (value) {
            if (value == null || value.isEmpty) return 'City is required';
            return null;
          },
        ),

        const SizedBox(height: 16),

        // State and ZIP Row
        Row(
          children: [
            // State
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                value: _selectedState,
                decoration: const InputDecoration(
                  labelText: 'State',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: states.map((state) {
                  return DropdownMenuItem(value: state, child: Text(state));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedState = value;
                  });
                },
                validator: (value) {
                  if (value == null) return 'State is required';
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),

            // ZIP Code
            Expanded(
              child: TextFormField(
                controller: _zipController,
                decoration: const InputDecoration(
                  labelText: 'ZIP Code',
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) return 'Required';
                  if (value.length != 5) return 'Invalid ZIP';
                  return null;
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Security Notice
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Row(
            children: [
              Icon(Icons.lock, color: Colors.green[700], size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Your payment information is encrypted and secure.',
                  style: TextStyle(fontSize: 12, color: Colors.green[900]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _submitRegistration() async {
    if (!_paymentFormKey.currentState!.validate()) return;
    if (_selectedClass == null) return;

    // Validate no-show fee acknowledgment for online-renewal classes
    if (_selectedClass!.courseType == 'online-renewal' &&
        !_noShowFeeAcknowledged) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.warning, color: Colors.white),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Please acknowledge the \$15 no-show fee policy to continue',
                  style: TextStyle(fontSize: 14),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.orange[700],
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final userData = ref.read(userDataProvider).value;
      final firestore = FirebaseFirestore.instance;

      // STEP 1: Process Payment
      // Create payment request
      final paymentRequest = PaymentRequest(
        amount: _selectedClass!.price,
        cardNumber: _cardNumberController.text,
        expirationMonth: _selectedMonth!,
        expirationYear: _selectedYear!,
        cvv: _cvvController.text,
        cardholderName: _cardHolderController.text,
        billingAddress: BillingAddress(
          street: _streetAddressController.text,
          street2: _addressLine2Controller.text.isNotEmpty
              ? _addressLine2Controller.text
              : null,
          city: _cityController.text,
          state: _selectedState!,
          zipCode: _zipController.text,
        ),
        description:
            'CPR Class Registration - ${DateFormat('MMM d, y').format(_selectedClass!.classDate)}',
        metadata: {
          'classId': _selectedClass!.id,
          'courseType': _selectedClass!.courseType,
          'userId': userData?.id ?? '',
        },
      );

      // Process payment through Authorize.net
      final paymentService = AuthorizeNetService();
      final paymentResponse = await paymentService.processPayment(
        paymentRequest,
      );

      // Handle payment failure
      if (!paymentResponse.success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(paymentResponse.message ?? 'Payment failed'),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 5),
            ),
          );
        }
        return;
      }

      // STEP 2: Create Registration in Firestore
      final registrationData = {
        'firstName': userData?.firstName ?? '',
        'lastName': userData?.lastName ?? '',
        'email': userData?.email ?? '',
        'phone': userData?.phone ?? '',
        'userId': userData?.id ?? '',
        'classId': _selectedClass!.id,
        'courseType': _selectedClass!.courseType,
        'classDate': Timestamp.fromDate(_selectedClass!.classDate),
        'timeSlot': _selectedClass!.timeSlot,
        'amountPaid': _selectedClass!.price,
        'paymentStatus': 'completed',
        'transactionId': paymentResponse.transactionId,
        'authCode': paymentResponse.authCode,
        'last4': paymentResponse.last4,
        'cardType': paymentResponse.cardType?.name,
        'registeredAt': Timestamp.now(),
      };

      await firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('cpr_registrations')
          .add(registrationData);

      // STEP 3: Update class enrollment count
      await firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('cpr_classes')
          .doc(_selectedClass!.id)
          .update({'currentEnrollment': FieldValue.increment(1)});

      // STEP 4: Create Trello Card (non-blocking)
      try {
        // TODO: For testing - replace with your actual Trello credentials
        // TODO: Move to Cloud Functions for production (see trello_service.dart)

        debugPrint('🔷 Starting Trello card creation...');
        debugPrint(
          '🔷 Key length: ${trelloKey.length}, Token length: ${trelloToken.length}',
        );

        final trello = TrelloClient(key: trelloKey, token: trelloToken);

        // Build card title and description
        final cardTitle =
            'CPR Registration: ${userData?.firstName ?? ''} ${userData?.lastName ?? ''}';

        final cardDesc =
            '''
Name: ${userData?.firstName ?? ''} ${userData?.lastName ?? ''}
Email: ${userData?.email ?? ''}
Phone: ${userData?.phone ?? 'Not provided'}

CPR Course: ${_selectedClass!.courseType == 'in-person' ? 'In-Person Class' : 'Online (Renewal)'}
Class Date: ${DateFormat('MMMM d, y').format(_selectedClass!.classDate)}
${_selectedClass!.timeSlot != null ? 'Time: ${_selectedClass!.timeSlot}' : ''}

Payment Details:
Card Type: ${paymentResponse.cardType?.name ?? 'Unknown'}
Last 4: ${paymentResponse.last4 ?? 'N/A'}
Transaction ID: ${paymentResponse.transactionId}
Auth Code: ${paymentResponse.authCode ?? 'N/A'}

Address:
${_streetAddressController.text}
${_addressLine2Controller.text.isNotEmpty ? '${_addressLine2Controller.text}\n' : ''}${_cityController.text}, ${_selectedState} ${_zipController.text}

Order Total: \$${_selectedClass!.price.toStringAsFixed(2)}
Payment Status: Completed
Registered: ${DateFormat('MMM d, y h:mm a').format(DateTime.now())}
'''
                .trim();

        debugPrint('🔷 Card title: $cardTitle');
        debugPrint('🔷 Looking for board: "Katie\'s Board"');
        debugPrint('🔷 Looking for list: "Training payments"');

        final result = await trello.addCardToBoardListByName(
          boardName: "Katie's Board",
          listName: "Training payments",
          cardName: cardTitle,
          description: cardDesc,
          due: _selectedClass!.classDate,
        );

        debugPrint('✅ Katie\'s Board card created! Card ID: ${result['id']}');

        // Also create card for HR board
        debugPrint('🔷 Creating HR Board card...');

        final hrCardTitle =
            'New submission from ${_selectedClass!.courseType == 'in-person' ? 'IN-PERSON' : 'ONLINE'} Employee: CPR: ${userData?.firstName ?? ''} ${userData?.lastName ?? ''}';

        // Format class date nicely
        final classDateFormatted = DateFormat(
          'EEEE, MMMM d',
        ).format(_selectedClass!.classDate);
        final classTimeFormatted = _selectedClass!.timeSlot ?? 'TBD';

        final hrCardDesc =
            '''
Name: ${userData?.firstName ?? ''} ${userData?.lastName ?? ''}

Email: ${userData?.email ?? ''}

Mobile Phone: ${userData?.phone ?? 'Not provided'}

In Class Date: $classDateFormatted at $classTimeFormatted


Order

1 ${_selectedClass!.courseType == 'in-person' ? 'In Person Class' : 'Online Renewal Class'}: \$${_selectedClass!.price.toStringAsFixed(2)}

Sub Total: \$${_selectedClass!.price.toStringAsFixed(2)}
Total: \$${_selectedClass!.price.toStringAsFixed(2)}
'''
                .trim();

        final hrResult = await trello.addCardToBoardListByName(
          boardName: "Human Resources",
          listName: "CPR Enrollment",
          cardName: hrCardTitle,
          description: hrCardDesc,
          due: _selectedClass!.classDate,
        );

        debugPrint('✅ HR Board card created! Card ID: ${hrResult['id']}');
      } catch (e, stackTrace) {
        // Log error but don't fail the registration
        debugPrint('❌ Trello card creation failed: $e');
        debugPrint('Stack trace: $stackTrace');
      }

      // STEP 5: Show success and close
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Registration Successful!',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Confirmation sent to ${userData?.email ?? ''}',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 2),
                const Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.white70, size: 14),
                    SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Check your spam folder if you don\'t see it',
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Transaction ID: ${paymentResponse.transactionId}',
                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 8),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } on PaymentException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Payment Error: ${e.message}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.red[700],
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.warning_amber, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Registration Error: ${e.toString()}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.orange[800],
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}
