import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import '../../../shared/widgets/overlay_drawer.dart';
import '../../authentication/providers/user_provider.dart';
import '../../forms/providers/maintenance_provider.dart';
import 'maintenance_queue_card.dart';

class MaintenanceQueueDialog extends ConsumerWidget {
  const MaintenanceQueueDialog({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool mobile = MediaQuery.of(context).size.width < 600;
    final user = ref.watch(userDataProvider).asData?.value;
    final club = user?.club;
    final requestsAsync = ref.watch(maintenanceRequestsProvider);

    return WillPopScope(
      onWillPop: () async {
        closeOverlayDrawer();
        return true;
      },
      child: Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: mobile ? 16 : 32,
          vertical: mobile ? 16 : 24,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(mobile ? 16 : 20),
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          constraints: BoxConstraints(
            maxWidth: mobile ? MediaQuery.of(context).size.width - 32 : 700,
            maxHeight: mobile
                ? MediaQuery.of(context).size.height * 0.8
                : MediaQuery.of(context).size.height * 0.8,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.blueGrey[50]!, Colors.white],
            ),
            borderRadius: BorderRadius.circular(mobile ? 16 : 20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                spreadRadius: 5,
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.all(mobile ? 16 : 20),
            child: Column(
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Maintenance Requests',
                      style: GoogleFonts.roboto(
                        fontSize: mobile ? 20 : 24,
                        fontWeight: FontWeight.w900,
                        color: Colors.blueGrey[900],
                      ),
                    ),
                    Row(
                      children: [
                        if (user?.isAdmin == true)
                          Consumer(
                            builder: (context, ref, _) {
                              final selectedClub =
                                  ref.watch(maintenanceClubFilterProvider);

                              List<String> clubs = [
                                'All',
                                'South',
                                'Keizer',
                                'Battle Creek',
                                'Lancaster',
                                'West Salem',
                                'Illahe',
                                'Creekside'
                              ];

                              return PopupMenuButton<String>(
                                tooltip: 'Filter by Club',
                                icon: const Icon(Icons.filter_list,
                                    color: Colors.blueGrey),
                                onSelected: (club) {
                                  ref
                                      .read(maintenanceClubFilterProvider
                                          .notifier)
                                      .state = club;
                                },
                                itemBuilder: (context) {
                                  return clubs.map((club) {
                                    return PopupMenuItem<String>(
                                      value: club,
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(club),
                                          if (club == selectedClub)
                                            const Icon(Icons.check,
                                                color: Colors.green, size: 18),
                                        ],
                                      ),
                                    );
                                  }).toList();
                                },
                              );
                            },
                          ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: Icon(Icons.close, color: Colors.blueGrey[700]),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(color: Colors.blueGrey),
                const SizedBox(height: 10),
                Expanded(
                  child: requestsAsync.when(
                    data: (requests) {
                      final isAdmin = user?.isAdmin ?? false;
                      final selectedClub =
                          ref.watch(maintenanceClubFilterProvider);

                      final filtered = isAdmin
                          ? (selectedClub == 'All'
                              ? requests
                              : requests
                                  .where((r) =>
                                      r['responses']?['0'] == selectedClub)
                                  .toList())
                          : requests
                              .where((r) => r['responses']?['0'] == club)
                              .toList();

                      if (filtered.isEmpty) {
                        return Expanded(
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(
                                  height: 200,
                                  child: Lottie.asset(
                                    'assets/lottie/no_documents.json',
                                    repeat: true,
                                    animate: true,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  "No Requests Yet",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.blueGrey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return ListView.builder(
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final request = filtered[index];
                          return MaintenanceQueueCard(
                            request: request,
                            index: index, // 🆕 pass index
                          );
                        },
                      );
                    },
                    loading: () => const Center(
                      child: CircularProgressIndicator(),
                    ),
                    error: (e, stackTrace) => Center(
                      child: Text(
                        'Error loading requests. See console for details. $e',
                        style: TextStyle(color: Colors.red[700]),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> showCourtneyLoadingDialog(BuildContext context) async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(strokeWidth: 3),
              const SizedBox(width: 20),
              Flexible(
                child: Text(
                  'Courtney is writing your article...',
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.blueGrey[800],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
