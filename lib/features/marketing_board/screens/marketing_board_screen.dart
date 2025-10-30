import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../marketing_card.dart';
import '../providers/marketing_board_provider.dart';
import '../widgets/add_marketing_project_dialog.dart';

class MarketingBoardScreen extends StatelessWidget {
  const MarketingBoardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Expanded(
              child: Text("Marketing Projects"),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text("New Project",
                  style: TextStyle(color: Colors.white)),
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (_) => const AddMarketingProjectDialog(),
                );
              },
            ),
          ],
        ),
      ),
      body: const Padding(
        padding: EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MarketingBoardColumn(
                title: "Upcoming Projects",
                status: "upcoming",
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MarketingBoardColumn(
                title: "In Progress",
                status: "in_progress",
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: MarketingBoardColumn(
                title: "Completed",
                status: "completed",
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MarketingBoardColumn extends ConsumerWidget {
  final String title;
  final String status;

  const MarketingBoardColumn({
    super.key,
    required this.title,
    required this.status,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(marketingProjectsByStatusProvider(status));

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Colors.blueGrey,
              borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
            ),
            width: double.infinity,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: projectsAsync.when(
              data: (projects) {
                if (projects.isEmpty) {
                  return const Center(child: Text("No projects yet"));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: projects.length,
                  itemBuilder: (context, index) {
                    final project = projects[index];
                    return MarketingCard(
                      project: project,
                      onTap: () {
                        // Next step: Open dialog here
                        // showDialog(...)
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
