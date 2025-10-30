import 'package:ch_connect/features/admin/programs_management/providers/programs_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../screens/program_details_screen.dart';

class TrainingManagementScreen extends ConsumerWidget {
  const TrainingManagementScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programsAsyncValue = ref.watch(programsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Training Management'),
      ),
      body: programsAsyncValue.when(
        data: (programs) => ListView.builder(
          itemCount: programs.length,
          itemBuilder: (context, index) {
            final program = programs[index];
            Card(
              margin: const EdgeInsets.symmetric(vertical: 8.0),
              child: InkWell(
                onTap: () {
                  // Navigate to Program Details Screen
                  // Navigator.of(context).push(
                  //   MaterialPageRoute(
                  //     builder: (context) => ProgramDetailsScreen(program: program, businessId: '',),
                  //   ),
                  // );
                },
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.event_note, // Program icon
                        size: 40,
                        color: Colors.blueGrey[700],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              program.name,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              program.description.isNotEmpty
                                  ? program.description
                                  : "No description provided.",
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );

          },
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(child: Text('Error: $error')),
      ),
    );
  }
}
