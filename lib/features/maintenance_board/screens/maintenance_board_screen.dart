import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/board_type_provider.dart';
import '../widget/maintenance_board_column.dart';

class MaintenanceBoardScreen extends ConsumerWidget {
  const MaintenanceBoardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedBoard = ref.watch(selectedBoardTypeProvider);

    final isMobile = MediaQuery.of(context).size.width < 800;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    boardName(selectedBoard),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.blueGrey[900],
                        ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    onSelected: (value) => ref
                        .read(selectedBoardTypeProvider.notifier)
                        .state = value,
                    icon: const Icon(Icons.arrow_drop_down),
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                          value: 'general', child: Text('Maintenance')),
                      const PopupMenuItem(
                          value: 'pool', child: Text('Pool Maintenance')),
                      const PopupMenuItem(value: 'it', child: Text('IT Board')),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: isMobile
                    ? const Center(
                        child: Text("Board view not available on mobile yet."))
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                              child: MaintenanceBoardColumn(
                                  status: 'new',
                                  title: 'New',
                                  boardType: selectedBoard)),
                          const SizedBox(width: 12),
                          Expanded(
                              child: MaintenanceBoardColumn(
                                  status: 'in_progress',
                                  title: 'In Progress',
                                  boardType: selectedBoard)),
                          const SizedBox(width: 12),
                          Expanded(
                              child: MaintenanceBoardColumn(
                                  status: 'complete',
                                  title: 'Complete',
                                  boardType: selectedBoard)),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String boardName(String key) {
    switch (key) {
      case 'pool':
        return 'Pool Maintenance Board';
      case 'it':
        return 'IT Support Board';
      default:
        return 'Maintenance Board';
    }
  }
}

class _BoardColumn extends StatelessWidget {
  final String title;

  const _BoardColumn({required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            blurRadius: 10,
            color: Colors.black12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.blueGrey[800],
                ),
          ),
          const SizedBox(height: 8),
          const Expanded(
            child: Center(child: Text('Coming soon...')),
          ),
        ],
      ),
    );
  }
}
