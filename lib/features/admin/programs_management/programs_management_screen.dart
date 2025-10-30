import 'package:ch_connect/features/admin/programs_management/providers/programs_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../authentication/providers/user_provider.dart';
import '../screens/program_details_screen.dart';
import 'dialogs/add_program_dialog.dart';
import 'dialogs/edit_program_dialog.dart';

class ProgramsManagementScreen extends ConsumerWidget {
  const ProgramsManagementScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programsAsyncValue = ref.watch(programsProvider);
    final userAsyncValue = ref.watch(userDataProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Programs Management'),
      ),
      body: userAsyncValue.when(
        data: (user) {
          print('Fetched Business ID: ${user?.businessId}');

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                    vertical: 16.0, horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Business ID: ${user?.businessId}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 15),
                    ElevatedButton.icon(
                      onPressed: () {
                        _showAddProgramDialog(context, ref);
                      },
                      icon: const Icon(Icons.add, color: Colors.white),
                      label: const Text(
                        'Add Program',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: programsAsyncValue.when(
                  data: (programs) => programs.isEmpty
                      ? const Center(
                          child: Text(
                            'No programs available. Click "Add Program" to create one.',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        )
                      : _buildProgramGrid(context, ref, programs),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (error, stack) => Center(child: Text('Error: $error')),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }

  Widget _buildProgramGrid(
      BuildContext context, WidgetRef ref, List<dynamic> programs) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Adjust number of columns based on screen width
        int crossAxisCount;
        if (constraints.maxWidth >= 1200) {
          crossAxisCount = 5; // Large screen
        } else if (constraints.maxWidth >= 800) {
          crossAxisCount = 4; // Medium screen
        } else if (constraints.maxWidth >= 600) {
          crossAxisCount = 2; // Tablet
        } else {
          crossAxisCount = 1; // Mobile
        }

        return GridView.builder(
          padding: const EdgeInsets.all(8.0), // Adjust grid padding
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12.0, // Reduce spacing
            mainAxisSpacing: 12.0, // Reduce spacing
            childAspectRatio: 3 / 2, // Adjust aspect ratio for sleeker cards
          ),
          itemCount: programs.length,
          itemBuilder: (context, index) {
            final program = programs[index];
            return _buildProgramTile(context, ref, program);
          },
        );
      },
    );
  }

  Widget _buildProgramTile(
      BuildContext context, WidgetRef ref, dynamic program) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 5, top: 10, bottom: 10),
      child: Card(
        elevation: 5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.0),
        ),
        child: InkWell(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) {
                  final user = ref.read(userDataProvider).value;
                  if (kDebugMode) {
                    print(user?.businessId);
                  }
                  if (user == null || user.businessId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text('Unable to fetch business details')),
                    );
                    return const SizedBox();
                  }
                  if (kDebugMode) {
                    print(user.businessId);
                  }
                  return ProgramDetailsScreen(
                    program: program,
                    businessId: user.businessId ?? 'default_business_id',
                  );
                },
              ),
            );
          },
          borderRadius: BorderRadius.circular(20.0),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20.0),
              image: program.imageUrl != null && program.imageUrl.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(program.imageUrl),
                      fit: BoxFit.contain,
                    )
                  : null,
              color: Colors.grey[300], // Fallback color if no image is provided
            ),
            child: Stack(
              children: [
                // Semi-transparent Black Overlay at the Bottom
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 60,
                    // Adjust height for the overlay
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withOpacity(0.9),
                      // Semi-transparent black
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(20.0),
                      ),
                    ),
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      program.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                // Archived Badge
                if (program.isArchived)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Archived',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                // Edit Button
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton(
                    icon: const Icon(Icons.edit, color: Colors.blueGrey),
                    tooltip: 'Edit Program',
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (_) =>
                            EditProgramDialog(ref: ref, program: program),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAddProgramDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (_) => AddProgramDialog(ref: ref),
    );
  }
}
