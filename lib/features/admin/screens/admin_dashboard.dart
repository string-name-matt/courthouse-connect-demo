import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../home/main/main_screen.dart';

class AdminDashboard extends ConsumerWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final isTabActive = ref.watch(isAdminTabActiveProvider);

    if (!isTabActive) {
      // 🧠 Don’t trigger reads until Admin tab is selected
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      appBar: isMobile
          ? AppBar(
              title: const Text("Admin Dashboard",
                  style: TextStyle(color: Colors.white)),
              backgroundColor: Colors.blueGrey[800],
            )
          : null,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMobile)
              Text(
                "Admin Dashboard",
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
              ),
            const SizedBox(height: 20),
            FutureBuilder<List<dynamic>>(
              future: Future.wait([
                _getTotalEmployees(),
                _getProgramNames(),
                _getUpcomingAnniversaries(),
                _getEmployeesByJobTitle(),
                _getCPRClassCount(),
              ]),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildShimmerLoader(isMobile);
                }
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Error loading data',
                        style: TextStyle(color: Colors.red, fontSize: 16)),
                  );
                }

                final totalEmployees = snapshot.data![0] as int;
                final programNames = snapshot.data![1] as List<String>;
                final upcomingAnniversariesData =
                    snapshot.data![2] as Map<String, dynamic>;
                final employeesByJobTitle =
                    snapshot.data![3] as Map<String, int>;
                final cprClassData = snapshot.data![4] as Map<String, dynamic>;

                final totalPrograms = programNames.length;
                final anniversaryCount =
                    upcomingAnniversariesData['count'] as int;
                final anniversaryNames =
                    upcomingAnniversariesData['names'] as List<String>;
                final totalCPRClasses = cprClassData['total'] as int;
                final upcomingCPRClasses = cprClassData['upcoming'] as int;

                return GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: isMobile ? 1 : 4,
                    crossAxisSpacing: 16.0,
                    mainAxisSpacing: 16.0,
                    mainAxisExtent: isMobile ? 200 : 250,
                  ),
                  children: [
                    _buildStatCardWithScrollableDetails(
                      title: "Total Employees",
                      countWidget: Text(
                        "$totalEmployees",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey[900],
                        ),
                      ),
                      icon: Icons.people,
                      detailsWidget: _buildJobTitleList(employeesByJobTitle),
                      context: context,
                      cardHeight: isMobile ? 200 : 250,
                    ),
                    _buildStatCardWithScrollableDetails(
                      title: "Total Programs",
                      countWidget: Text(
                        "$totalPrograms",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey[900],
                        ),
                      ),
                      icon: Icons.sports_volleyball,
                      detailsWidget: _buildProgramsList(programNames),
                      context: context,
                      cardHeight: isMobile ? 200 : 250,
                    ),
                    _buildStatCardWithScrollableDetails(
                      title: "Upcoming Anniversaries",
                      countWidget: Text(
                        "$anniversaryCount",
                        style: TextStyle(
                          fontSize: isMobile ? 16 : 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey[900],
                        ),
                      ),
                      icon: Icons.cake,
                      detailsWidget: _buildAnniversariesList(anniversaryNames),
                      context: context,
                      cardHeight: isMobile ? 200 : 250,
                    ),
                    _buildStatCardWithAction(
                      title: "CPR Classes",
                      countWidget: Column(
                        children: [
                          Text(
                            "$totalCPRClasses",
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueGrey[900],
                            ),
                          ),
                          Text(
                            "$upcomingCPRClasses upcoming",
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                      icon: Icons.health_and_safety,
                      actionLabel: "Manage Classes",
                      onAction: () {
                        Navigator.pushNamed(context, '/admin/cpr-management');
                      },
                      context: context,
                      cardHeight: isMobile ? 200 : 250,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<int> _getTotalEmployees() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .get();
    // Filter out old email-based doc IDs
    return snapshot.docs.where((doc) => !doc.id.contains('@')).length;
  }

  Future<List<String>> _getProgramNames() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('programs')
        .get();
    return snapshot.docs.map((doc) => doc['name'] as String).toList();
  }

  Future<Map<String, dynamic>> _getUpcomingAnniversaries() async {
    try {
      final now = DateTime.now();
      final nextWeek = now.add(const Duration(days: 7));

      final snapshot = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('authorized_users')
          .get();

      // Filter out old email-based doc IDs
      final filteredDocs = snapshot.docs.where((doc) => !doc.id.contains('@'));

      final anniversaries = filteredDocs.where((doc) {
        final hireDateString = doc.data().containsKey('hireDate')
            ? doc['hireDate'] as String?
            : null;
        if (hireDateString == null || hireDateString.isEmpty) {
          debugPrint("Hire date missing for doc ID: ${doc.id}");
          return false;
        }
        try {
          final parts = hireDateString.split('/');
          final month = int.parse(parts[0]);
          final day = int.parse(parts[1]);
          final hireYear = int.parse(parts[2]);

          final anniversary = DateTime(now.year, month, day);
          final adjusted = anniversary.isBefore(now)
              ? DateTime(now.year + 1, month, day)
              : anniversary;

          return adjusted.isBefore(nextWeek);
        } catch (e) {
          debugPrint("Error parsing hire date: ${doc.id} → $e");
          return false;
        }
      }).toList();

      final formatted = anniversaries.map((doc) {
        final parts = (doc['hireDate'] as String).split('/');
        final name = '${doc['firstName']} ${doc['lastName']}';
        final date = '${parts[0]}/${parts[1]}';
        final years = DateTime.now().year - int.parse(parts[2]);

        return '$name ($date - $years year${years > 1 ? 's' : ''})';
      }).toList();

      return {'count': anniversaries.length, 'names': formatted};
    } catch (e) {
      debugPrint("Error fetching anniversaries: $e");
      return {'count': 0, 'names': []};
    }
  }

  Future<Map<String, int>> _getEmployeesByJobTitle() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('businesses')
        .doc('courthouse_club_fitness')
        .collection('authorized_users')
        .get();

    final counts = <String, int>{};
    // Filter out old email-based doc IDs
    final filteredDocs = snapshot.docs.where((doc) => !doc.id.contains('@'));

    for (var doc in filteredDocs) {
      final data = doc.data();
      final jobTitle = data['jobTitle'] ?? 'Unknown';
      counts[jobTitle] = (counts[jobTitle] ?? 0) + 1;
    }
    return counts;
  }

  Future<Map<String, dynamic>> _getCPRClassCount() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('businesses')
          .doc('courthouse_club_fitness')
          .collection('cpr_classes')
          .where('isActive', isEqualTo: true)
          .get();

      final now = DateTime.now();
      final upcomingClasses = snapshot.docs.where((doc) {
        final classDate = (doc.data()['classDate'] as Timestamp).toDate();
        return classDate.isAfter(now);
      }).length;

      return {
        'total': snapshot.docs.length,
        'upcoming': upcomingClasses,
      };
    } catch (e) {
      debugPrint("Error fetching CPR classes: $e");
      return {'total': 0, 'upcoming': 0};
    }
  }

  Widget _buildStatCardWithScrollableDetails({
    required String title,
    required Widget countWidget,
    required IconData icon,
    required Widget detailsWidget,
    required BuildContext context,
    required double cardHeight,
  }) {
    return SizedBox(
      height: cardHeight,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(icon, size: 40, color: Colors.blueGrey[600]),
              const SizedBox(height: 10),
              Text(title,
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.blueGrey[800],
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              countWidget,
              const SizedBox(height: 5),
              Expanded(child: SingleChildScrollView(child: detailsWidget)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildJobTitleList(Map<String, int> map) {
    if (map.isEmpty) {
      return const Text("No breakdown available",
          style: TextStyle(fontSize: 12));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: map.entries
          .map((e) => Text("${e.key}: ${e.value}",
              style: const TextStyle(fontSize: 12)))
          .toList(),
    );
  }

  Widget _buildProgramsList(List<String> programs) {
    if (programs.isEmpty) {
      return const Text("No programs available",
          style: TextStyle(fontSize: 12));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: programs
          .map((name) => Text(name, style: const TextStyle(fontSize: 12)))
          .toList(),
    );
  }

  Widget _buildAnniversariesList(List<String> names) {
    if (names.isEmpty) {
      return const Text("No upcoming anniversaries",
          style: TextStyle(fontSize: 12));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: names
          .map((name) => Text(name, style: const TextStyle(fontSize: 12)))
          .toList(),
    );
  }

  Widget _buildStatCardWithAction({
    required String title,
    required Widget countWidget,
    required IconData icon,
    required String actionLabel,
    required VoidCallback onAction,
    required BuildContext context,
    required double cardHeight,
  }) {
    return SizedBox(
      height: cardHeight,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.blueGrey[600]),
              const SizedBox(height: 10),
              Text(title,
                  style: TextStyle(
                      fontSize: 16,
                      color: Colors.blueGrey[800],
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 5),
              countWidget,
              const SizedBox(height: 15),
              // ElevatedButton.icon(
              //   onPressed: onAction,
              //   icon: const Icon(Icons.settings, size: 16),
              //   label: Text(actionLabel),
              //   style: ElevatedButton.styleFrom(
              //     backgroundColor: Colors.blueGrey[700],
              //     foregroundColor: Colors.white,
              //     padding:
              //         const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerLoader(bool isMobile) {
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isMobile ? 1 : 4,
        crossAxisSpacing: 16.0,
        mainAxisSpacing: 16.0,
        mainAxisExtent: isMobile ? 200 : 250,
      ),
      children: List.generate(4, (index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    height: 40,
                    width: 40,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(height: 16, width: 80, color: Colors.grey[300]),
                  const SizedBox(height: 5),
                  Container(height: 24, width: 60, color: Colors.grey[300]),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
