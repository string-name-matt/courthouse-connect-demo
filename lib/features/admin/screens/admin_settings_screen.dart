import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../models/cpr_class_model.dart';
import '../../../utils/utils.dart';
import '../../courtneys_corner/screens/article_management_screen.dart';

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<AdminSettingsScreen> createState() =>
      _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen>
    with SingleTickerProviderStateMixin {
  String? _selectedSetting;
  late TabController _cprTabController;

  @override
  void initState() {
    super.initState();
    _cprTabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _cprTabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If a setting is selected, show that widget
    if (_selectedSetting != null) {
      return _buildSettingWidget(_selectedSetting!);
    }

    // Otherwise show the settings dashboard
    return _buildSettingsDashboard();
  }

  Widget _buildSettingsDashboard() {
    final isMobileDevice = isMobile(context);

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.blueGrey[300],
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manage Settings',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blueGrey[800],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Configure various aspects of the application',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: isMobileDevice
                  ? GridView.count(
                      crossAxisCount: 1,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 3,
                      children: _buildSettingCards(),
                    )
                  : Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: GridView.count(
                          crossAxisCount: 3,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                          childAspectRatio: 1.6,
                          children: _buildSettingCards(),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSettingCards() {
    return [
      _buildSettingCard(
        title: 'CPR Classes',
        description:
            'Manage CPR class schedules, registrations, and pricing',
        icon: Icons.health_and_safety,
        color: Colors.red,
        settingKey: 'cpr',
      ),
      _buildSettingCard(
        title: 'Article Management',
        description:
            'Manage help articles, categories, and Courtney\'s Corner content',
        icon: Icons.article,
        color: Colors.teal,
        settingKey: 'articles',
      ),
      _buildSettingCard(
        title: 'Forms',
        description: 'Configure employee forms and templates',
        icon: Icons.description,
        color: Colors.blue,
        settingKey: 'forms',
        isComingSoon: true,
      ),
      _buildSettingCard(
        title: 'Notifications',
        description:
            'Set up email and push notification preferences',
        icon: Icons.notifications,
        color: Colors.orange,
        settingKey: 'notifications',
        isComingSoon: true,
      ),
      _buildSettingCard(
        title: 'Integrations',
        description: 'Manage third-party service connections',
        icon: Icons.link,
        color: Colors.purple,
        settingKey: 'integrations',
        isComingSoon: true,
      ),
      _buildSettingCard(
        title: 'System',
        description: 'General system configuration and preferences',
        icon: Icons.settings,
        color: Colors.grey,
        settingKey: 'system',
        isComingSoon: true,
      ),
    ];
  }

  Widget _buildSettingCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required String settingKey,
    bool isComingSoon = false,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: isComingSoon
            ? null
            : () {
                // For articles, navigate directly to the screen
                if (settingKey == 'articles') {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ArticleManagementScreen(),
                    ),
                  );
                } else {
                  setState(() {
                    _selectedSetting = settingKey;
                  });
                }
              },
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  size: 40,
                  color: color,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (isComingSoon) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Coming Soon',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingWidget(String settingKey) {
    Widget content;

    switch (settingKey) {
      case 'cpr':
        content = _buildCPRSettingsWidget();
        break;
      case 'forms':
        content = const Center(child: Text('Forms Settings (Coming Soon)'));
        break;
      case 'notifications':
        content =
            const Center(child: Text('Notification Settings (Coming Soon)'));
        break;
      case 'integrations':
        content =
            const Center(child: Text('Integrations Settings (Coming Soon)'));
        break;
      case 'system':
        content = const Center(child: Text('System Settings (Coming Soon)'));
        break;
      default:
        content = const Center(child: Text('Setting not found'));
    }

    final isMobileDevice = isMobile(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('CPR Class Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            setState(() {
              _selectedSetting = null;
            });
          },
        ),
      ),
      body: content,
    );
  }

  Widget _buildCPRSettingsWidget() {
    final isMobileDevice = isMobile(context);
    final firestore = FirebaseFirestore.instance;

    return Column(
      children: [
        // Stats Header
        StreamBuilder<QuerySnapshot>(
          stream: firestore
              .collection('businesses')
              .doc('courthouse_club_fitness')
              .collection('cpr_classes')
              .where('isActive', isEqualTo: true)
              .snapshots(),
          builder: (context, classSnapshot) {
            if (!classSnapshot.hasData) {
              return const SizedBox(
                  height: 100,
                  child: Center(child: CircularProgressIndicator()));
            }

            return StreamBuilder<QuerySnapshot>(
              stream: firestore
                  .collection('businesses')
                  .doc('courthouse_club_fitness')
                  .collection('cpr_registrations')
                  .snapshots(),
              builder: (context, regSnapshot) {
                if (!regSnapshot.hasData) {
                  return const SizedBox(
                      height: 100,
                      child: Center(child: CircularProgressIndicator()));
                }

                final classes = classSnapshot.data!.docs;
                final registrations = regSnapshot.data!.docs;

                final now = DateTime.now();
                final upcomingClasses = classes.where((doc) {
                  final classDate = (doc.data()
                      as Map<String, dynamic>)['classDate'] as Timestamp;
                  return classDate.toDate().isAfter(now);
                }).length;

                final totalRevenue = registrations.fold<double>(0, (sum, doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  if (data['paymentStatus'] == 'completed') {
                    return sum + (data['amountPaid'] as num).toDouble();
                  }
                  return sum;
                });

                return Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.white,
                  child: isMobileDevice
                      ? Column(
                          children: [
                            _buildStatCard(
                                'Total Classes',
                                classes.length.toString(),
                                Icons.class_,
                                Colors.blue),
                            const SizedBox(height: 8),
                            _buildStatCard(
                                'Upcoming',
                                upcomingClasses.toString(),
                                Icons.schedule,
                                Colors.orange),
                            const SizedBox(height: 8),
                            _buildStatCard(
                                'Registrations',
                                registrations.length.toString(),
                                Icons.people,
                                Colors.green),
                          ],
                        )
                      : Row(
                          children: [
                            Expanded(
                                child: _buildStatCard(
                                    'Total Classes',
                                    classes.length.toString(),
                                    Icons.class_,
                                    Colors.blue)),
                            const SizedBox(width: 16),
                            Expanded(
                                child: _buildStatCard(
                                    'Upcoming',
                                    upcomingClasses.toString(),
                                    Icons.schedule,
                                    Colors.orange)),
                            const SizedBox(width: 16),
                            Expanded(
                                child: _buildStatCard(
                                    'Registrations',
                                    registrations.length.toString(),
                                    Icons.people,
                                    Colors.green)),
                            // const SizedBox(width: 16),
                            // Expanded(
                            //     child: _buildStatCard(
                            //         'Revenue',
                            //         '\$${totalRevenue.toStringAsFixed(0)}',
                            //         Icons.attach_money,
                            //         Colors.purple)),
                          ],
                        ),
                );
              },
            );
          },
        ),

        // Add Class Button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.white,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton.icon(
                onPressed: () => _showAddClassDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Class'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blueGrey[700],
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ],
          ),
        ),

        // Tabs for In-Person vs Online
        Container(
          color: Colors.blueGrey[200],
          child: TabBar(
            controller: _cprTabController,
            tabs: const [
              Tab(icon: Icon(Icons.people), text: 'In-Person Classes'),
              Tab(icon: Icon(Icons.computer), text: 'Online (Renewal)'),
            ],
          ),
        ),

        // Tab Content
        Expanded(
          child: TabBarView(
            controller: _cprTabController,
            children: [
              _buildClassList('in-person', isMobileDevice),
              _buildClassList('online-renewal', isMobileDevice),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800]),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClassList(String courseType, bool isMobileDevice) {
    final firestore = FirebaseFirestore.instance;

    return StreamBuilder<QuerySnapshot>(
      stream: firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('cpr_classes')
          .where('courseType', isEqualTo: courseType)
          .where('isActive', isEqualTo: true)
          .orderBy('classDate', descending: false)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: SelectableText('Error: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.event_busy, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                Text(
                  'No classes scheduled',
                  style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _showAddClassDialog(courseType: courseType),
                  icon: const Icon(Icons.add),
                  label: const Text('Add First Class'),
                ),
              ],
            ),
          );
        }

        final classes = snapshot.data!.docs
            .map((doc) => CPRClass.fromFirestore(doc))
            .toList();

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: classes.length,
          itemBuilder: (context, index) {
            return _buildClassCard(classes[index], isMobileDevice);
          },
        );
      },
    );
  }

  Widget _buildClassCard(CPRClass cprClass, bool isMobileDevice) {
    final now = DateTime.now();
    final isPast = cprClass.classDate.isBefore(now);
    final enrollmentPercentage = cprClass.maxCapacity > 0
        ? (cprClass.currentEnrollment / cprClass.maxCapacity * 100)
        : 0.0;

    Color statusColor;
    if (isPast) {
      statusColor = Colors.grey;
    } else if (cprClass.isFull) {
      statusColor = Colors.red;
    } else if (enrollmentPercentage >= 75) {
      statusColor = Colors.orange;
    } else {
      statusColor = Colors.green;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 4,
                  height: 40,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, MMMM d, y')
                            .format(cprClass.classDate),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      if (cprClass.timeSlot != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.access_time,
                                size: 16, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(
                              cprClass.timeSlot!,
                              style: TextStyle(color: Colors.grey[700]),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (isPast)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'PAST',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  )
                else if (cprClass.isFull)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'FULL',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.red),
                    ),
                  ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Enrollment',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${cprClass.currentEnrollment} / ${cprClass.maxCapacity}',
                        style: const TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: enrollmentPercentage / 100,
                        backgroundColor: Colors.grey[200],
                        valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Price',
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '\$${cprClass.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () => _showRegistrationsDialog(cprClass),
                  icon: const Icon(Icons.people, size: 16),
                  label: Text('View ${cprClass.currentEnrollment}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue[700],
                    foregroundColor: Colors.white,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _showEditClassDialog(cprClass),
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _deleteClass(cprClass),
                  icon: const Icon(Icons.delete, size: 16),
                  label: const Text('Delete'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAddClassDialog({String? courseType}) {
    showDialog(
      context: context,
      builder: (context) => _AddEditClassDialog(
        courseType: courseType ??
            (_cprTabController.index == 0 ? 'in-person' : 'online-renewal'),
      ),
    );
  }

  void _showEditClassDialog(CPRClass cprClass) {
    showDialog(
      context: context,
      builder: (context) => _AddEditClassDialog(existingClass: cprClass),
    );
  }

  void _showRegistrationsDialog(CPRClass cprClass) {
    showDialog(
      context: context,
      builder: (context) => _RegistrationsDialog(cprClass: cprClass),
    );
  }

  Future<void> _deleteClass(CPRClass cprClass) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Class?'),
        content: Text(
            'Are you sure you want to delete the class on ${DateFormat('MMM d, y').format(cprClass.classDate)}?\n\nThis will also remove ${cprClass.currentEnrollment} registration(s).'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('cpr_classes')
            .doc(cprClass.id)
            .update({'isActive': false});

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Class deleted successfully')),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error deleting class: $e')),
          );
        }
      }
    }
  }
}

// Add/Edit Class Dialog
class _AddEditClassDialog extends StatefulWidget {
  final CPRClass? existingClass;
  final String courseType;

  const _AddEditClassDialog({
    this.existingClass,
    this.courseType = 'in-person',
  });

  @override
  State<_AddEditClassDialog> createState() => _AddEditClassDialogState();
}

class _AddEditClassDialogState extends State<_AddEditClassDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _selectedDate;
  late String _courseType;
  TimeOfDay? _startTime;
  TimeOfDay? _endTime;
  int _maxCapacity = 12;
  double _price = 48.00;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingClass != null) {
      _selectedDate = widget.existingClass!.classDate;
      _courseType = widget.existingClass!.courseType;
      _maxCapacity = widget.existingClass!.maxCapacity;
      _price = widget.existingClass!.price;

      // Parse existing time slot if it exists
      if (widget.existingClass!.timeSlot != null) {
        _parseTimeSlot(widget.existingClass!.timeSlot!);
      }
    } else {
      _selectedDate = DateTime.now().add(const Duration(days: 7));
      _courseType = widget.courseType;
      // Set default times
      if (_courseType == 'in-person') {
        _startTime = const TimeOfDay(hour: 10, minute: 0);
        _endTime = const TimeOfDay(hour: 12, minute: 0);
      } else {
        // Online classes just need start time
        _startTime = const TimeOfDay(hour: 10, minute: 0);
      }
    }
  }

  void _parseTimeSlot(String timeSlot) {
    // Parse format like "10:00 AM - 12:00 PM"
    try {
      final parts = timeSlot.split(' - ');
      if (parts.length == 2) {
        _startTime = _parseTime(parts[0]);
        _endTime = _parseTime(parts[1]);
      }
    } catch (e) {
      // If parsing fails, use defaults
      _startTime = const TimeOfDay(hour: 10, minute: 0);
      _endTime = const TimeOfDay(hour: 12, minute: 0);
    }
  }

  TimeOfDay _parseTime(String timeStr) {
    final cleaned = timeStr.trim();
    final isPM = cleaned.toLowerCase().contains('pm');
    final timeOnly = cleaned.replaceAll(RegExp(r'[APap][Mm]'), '').trim();
    final parts = timeOnly.split(':');
    int hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);

    if (isPM && hour != 12) hour += 12;
    if (!isPM && hour == 12) hour = 0;

    return TimeOfDay(hour: hour, minute: minute);
  }

  String _formatTimeSlot() {
    if (_startTime == null || _endTime == null) return '';
    return '${_formatTime(_startTime!)} - ${_formatTime(_endTime!)}';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final isMobileDevice = isMobile(context);

    return Dialog(
      child: Container(
        width: isMobileDevice ? double.infinity : 600,
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blueGrey[700],
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    widget.existingClass == null
                        ? Icons.add_circle
                        : Icons.edit,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    widget.existingClass == null
                        ? 'Add New Class'
                        : 'Edit Class',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: Form(
                key: _formKey,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Course Type
                      DropdownButtonFormField<String>(
                        value: _courseType,
                        decoration: const InputDecoration(
                          labelText: 'Course Type',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.category),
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
                          if (value != null) {
                            setState(() {
                              _courseType = value;
                              // Set default times when switching to in-person
                              if (value == 'in-person' && _startTime == null) {
                                _startTime =
                                    const TimeOfDay(hour: 10, minute: 0);
                                _endTime = const TimeOfDay(hour: 12, minute: 0);
                              }
                            });
                          }
                        },
                      ),

                      const SizedBox(height: 20),

                      // Date Picker
                      InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _selectedDate,
                            firstDate: DateTime.now(),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setState(() {
                              _selectedDate = date;
                            });
                          }
                        },
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Class Date',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.calendar_today),
                          ),
                          child: Text(
                            DateFormat('EEEE, MMMM d, y').format(_selectedDate),
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),

                      // Time Pickers
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final time = await showTimePicker(
                                  context: context,
                                  initialTime: _startTime ??
                                      const TimeOfDay(hour: 10, minute: 0),
                                );
                                if (time != null) {
                                  setState(() {
                                    _startTime = time;
                                  });
                                }
                              },
                              child: InputDecorator(
                                decoration: InputDecoration(
                                  labelText: _courseType == 'in-person'
                                      ? 'Start Time'
                                      : 'Class Time',
                                  border: const OutlineInputBorder(),
                                  prefixIcon: const Icon(Icons.access_time),
                                ),
                                child: Text(
                                  _startTime != null
                                      ? _formatTime(_startTime!)
                                      : 'Select time',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: _startTime != null
                                        ? Colors.black
                                        : Colors.grey,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_courseType == 'in-person') ...[
                            const SizedBox(width: 16),
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime: _endTime ??
                                        const TimeOfDay(hour: 12, minute: 0),
                                  );
                                  if (time != null) {
                                    setState(() {
                                      _endTime = time;
                                    });
                                  }
                                },
                                child: InputDecorator(
                                  decoration: const InputDecoration(
                                    labelText: 'End Time',
                                    border: OutlineInputBorder(),
                                    prefixIcon: Icon(Icons.access_time_filled),
                                  ),
                                  child: Text(
                                    _endTime != null
                                        ? _formatTime(_endTime!)
                                        : 'Select time',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: _endTime != null
                                          ? Colors.black
                                          : Colors.grey,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ] else
                            // Empty spacer for online classes to maintain layout
                            const Expanded(child: SizedBox()),
                        ],
                      ),

                      const SizedBox(height: 20),

                      // Capacity and Price Row
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: _maxCapacity.toString(),
                              decoration: const InputDecoration(
                                labelText: 'Max Capacity',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.people),
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty)
                                  return 'Required';
                                final num = int.tryParse(value);
                                if (num == null || num <= 0)
                                  return 'Must be > 0';
                                return null;
                              },
                              onChanged: (value) {
                                final num = int.tryParse(value);
                                if (num != null) _maxCapacity = num;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: TextFormField(
                              initialValue: _price.toStringAsFixed(2),
                              decoration: const InputDecoration(
                                labelText: 'Price',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.attach_money),
                                prefixText: '\$',
                              ),
                              keyboardType: TextInputType.number,
                              validator: (value) {
                                if (value == null || value.isEmpty)
                                  return 'Required';
                                final num = double.tryParse(value);
                                if (num == null || num < 0)
                                  return 'Must be ≥ 0';
                                return null;
                              },
                              onChanged: (value) {
                                final num = double.tryParse(value);
                                if (num != null) _price = num;
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(top: BorderSide(color: Colors.grey[300]!)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _saveClass,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.check),
                    label: Text(widget.existingClass == null
                        ? 'Create Class'
                        : 'Save Changes'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blueGrey[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveClass() async {
    if (!_formKey.currentState!.validate()) return;

    // Validate time slot
    if (_startTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a class time')),
      );
      return;
    }

    if (_courseType == 'in-person' && _endTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select an end time for in-person classes')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final firestore = FirebaseFirestore.instance;

      // Format time slot based on course type
      String? timeSlot;
      if (_courseType == 'in-person' &&
          _startTime != null &&
          _endTime != null) {
        timeSlot = _formatTimeSlot();
      } else if (_courseType == 'online-renewal' && _startTime != null) {
        timeSlot = _formatTime(_startTime!);
      }

      final classData = {
        'courseType': _courseType,
        'classDate': Timestamp.fromDate(_selectedDate),
        'timeSlot': timeSlot,
        'maxCapacity': _maxCapacity,
        'price': _price,
        'isActive': true,
      };

      if (widget.existingClass == null) {
        classData['currentEnrollment'] = 0;
        classData['createdAt'] = Timestamp.now();

        await firestore
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('cpr_classes')
            .add(classData);
      } else {
        await firestore
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('cpr_classes')
            .doc(widget.existingClass!.id)
            .update(classData);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(widget.existingClass == null
                ? 'Class added successfully'
                : 'Class updated successfully'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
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

// Registrations Dialog
class _RegistrationsDialog extends StatelessWidget {
  final CPRClass cprClass;

  const _RegistrationsDialog({required this.cprClass});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Registrations',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        DateFormat('MMMM d, y').format(cprClass.classDate),
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${cprClass.currentEnrollment} / ${cprClass.maxCapacity}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[900],
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('businesses')
                    .doc('courthouse_club_fitness')
                    .collection('cpr_registrations')
                    .where('classId', isEqualTo: cprClass.id)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const Center(child: Text('No registrations yet'));
                  }

                  final registrations = snapshot.data!.docs
                      .map((doc) => CPRRegistration.fromFirestore(doc))
                      .toList();

                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: registrations.length,
                    itemBuilder: (context, index) {
                      final reg = registrations[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 1,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: reg.paymentStatus == 'paid'
                                        ? Colors.green
                                        : Colors.orange,
                                    child: Text(
                                      '${index + 1}',
                                      style:
                                          const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          reg.fullName,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          reg.email,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: reg.paymentStatus == 'completed'
                                          ? Colors.green[50]
                                          : Colors.orange[50],
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: reg.paymentStatus == 'completed'
                                            ? Colors.green
                                            : Colors.orange,
                                      ),
                                    ),
                                    child: Text(
                                      reg.paymentStatus.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: reg.paymentStatus == 'completed'
                                            ? Colors.green[800]
                                            : Colors.orange[800],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Icon(Icons.phone,
                                      size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 6),
                                  Text(
                                    reg.phone,
                                    style: TextStyle(
                                        fontSize: 13, color: Colors.grey[700]),
                                  ),
                                  const SizedBox(width: 16),
                                  Icon(Icons.attach_money,
                                      size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 6),
                                  Text(
                                    '\$${reg.amountPaid.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[700],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Icon(Icons.calendar_today,
                                      size: 14, color: Colors.grey[600]),
                                  const SizedBox(width: 6),
                                  Text(
                                    DateFormat('MMM d, y')
                                        .format(reg.registeredAt),
                                    style: TextStyle(
                                        fontSize: 13, color: Colors.grey[700]),
                                  ),
                                ],
                              ),
                              const Divider(height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _showMoveDialog(context, reg),
                                    icon:
                                        const Icon(Icons.swap_horiz, size: 16),
                                    label: const Text('Move Class'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.blue[700],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        _deleteRegistration(context, reg),
                                    icon: const Icon(Icons.delete, size: 16),
                                    label: const Text('Remove'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteRegistration(
      BuildContext context, CPRRegistration registration) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Participant?'),
        content: Text(
          'Are you sure you want to remove ${registration.fullName} from this class?\n\n'
          'This will free up 1 spot in the class.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final firestore = FirebaseFirestore.instance;

        // Delete the registration
        await firestore
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('cpr_registrations')
            .doc(registration.id)
            .delete();

        // Decrement the class enrollment
        await firestore
            .collection('businesses')
            .doc('courthouse_club_fitness')
            .collection('cpr_classes')
            .doc(cprClass.id)
            .update({
          'currentEnrollment': FieldValue.increment(-1),
        });

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${registration.fullName} removed from class'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error removing participant: $e')),
          );
        }
      }
    }
  }

  Future<void> _showMoveDialog(
      BuildContext context, CPRRegistration registration) async {
    showDialog(
      context: context,
      builder: (context) => _MoveParticipantDialog(
        registration: registration,
        currentClass: cprClass,
      ),
    );
  }
}

// Move Participant Dialog
class _MoveParticipantDialog extends StatefulWidget {
  final CPRRegistration registration;
  final CPRClass currentClass;

  const _MoveParticipantDialog({
    required this.registration,
    required this.currentClass,
  });

  @override
  State<_MoveParticipantDialog> createState() => _MoveParticipantDialogState();
}

class _MoveParticipantDialogState extends State<_MoveParticipantDialog> {
  CPRClass? _selectedClass;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Move ${widget.registration.fullName}'),
      content: SizedBox(
        width: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.blue[200]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Select a new class to move this participant to:',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Available Classes',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('businesses')
                    .doc('courthouse_club_fitness')
                    .collection('cpr_classes')
                    // Temporarily removed isActive filter for debugging
                    .where('isActive', isEqualTo: true)
                    .orderBy('classDate', descending: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return SelectableText('Error: ${snapshot.error}');
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('No classes available from Firestore'),
                        const SizedBox(height: 8),
                        Text(
                          'Query returned ${snapshot.data?.docs.length ?? 0} documents',
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                        Text(
                          'hasData: ${snapshot.hasData}',
                          style:
                              TextStyle(fontSize: 11, color: Colors.grey[600]),
                        ),
                      ],
                    );
                  }

                  final now = DateTime.now();
                  final allClasses = snapshot.data!.docs
                      .map((doc) => CPRClass.fromFirestore(doc))
                      .toList();

                  // Filter: exclude current class, must be today or later, and not completely full
                  final classes = allClasses
                      .where((c) =>
                          c.id != widget.currentClass.id &&
                          c.classDate
                              .isAfter(now.subtract(const Duration(days: 1))) &&
                          c.currentEnrollment < c.maxCapacity)
                      .toList();

                  if (classes.isEmpty) {
                    return SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('No other classes available'),
                          const SizedBox(height: 16),
                          Text(
                            'Debug Info:',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Total active classes: ${allClasses.length}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[700]),
                          ),
                          Text(
                            'Current class ID: ${widget.currentClass.id}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[700]),
                          ),
                          Text(
                            'Today: ${DateFormat('MMM d, y').format(now)}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey[700]),
                          ),
                          const SizedBox(height: 12),
                          ...allClasses.map((c) {
                            final isCurrent = c.id == widget.currentClass.id;
                            final isAfterDate = c.classDate
                                .isAfter(now.subtract(const Duration(days: 1)));
                            final hasSpace =
                                c.currentEnrollment < c.maxCapacity;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    DateFormat('MMM d, y').format(c.classDate),
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11),
                                  ),
                                  Text(
                                    'Enrollment: ${c.currentEnrollment}/${c.maxCapacity}',
                                    style: TextStyle(
                                        fontSize: 10, color: Colors.grey[700]),
                                  ),
                                  Text(
                                    'Current class: $isCurrent | After date: $isAfterDate | Has space: $hasSpace',
                                    style: TextStyle(
                                        fontSize: 9, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    shrinkWrap: true,
                    itemCount: classes.length,
                    itemBuilder: (context, index) {
                      final cprClass = classes[index];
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
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.blue[50] : Colors.white,
                            border: Border.all(
                              color: isSelected
                                  ? Colors.blue[700]!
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
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      DateFormat('EEEE, MMM d, y')
                                          .format(cprClass.classDate),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    if (cprClass.timeSlot != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        cprClass.timeSlot!,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 2),
                                    Text(
                                      '${cprClass.courseType == 'in-person' ? 'In-Person' : 'Online'} • $spotsLeft spots left',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed:
              _selectedClass != null && !_isLoading ? _moveParticipant : null,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Move'),
        ),
      ],
    );
  }

  Future<void> _moveParticipant() async {
    if (_selectedClass == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final firestore = FirebaseFirestore.instance;
      final batch = firestore.batch();

      // Update the registration with new class details
      final registrationRef = firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('cpr_registrations')
          .doc(widget.registration.id);

      batch.update(registrationRef, {
        'classId': _selectedClass!.id,
        'courseType': _selectedClass!.courseType,
        'classDate': Timestamp.fromDate(_selectedClass!.classDate),
        'timeSlot': _selectedClass!.timeSlot,
      });

      // Decrement old class enrollment
      final oldClassRef = firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('cpr_classes')
          .doc(widget.currentClass.id);

      batch.update(oldClassRef, {
        'currentEnrollment': FieldValue.increment(-1),
      });

      // Increment new class enrollment
      final newClassRef = firestore
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('cpr_classes')
          .doc(_selectedClass!.id);

      batch.update(newClassRef, {
        'currentEnrollment': FieldValue.increment(1),
      });

      await batch.commit();

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${widget.registration.fullName} moved to ${DateFormat('MMM d').format(_selectedClass!.classDate)}',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error moving participant: $e')),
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
