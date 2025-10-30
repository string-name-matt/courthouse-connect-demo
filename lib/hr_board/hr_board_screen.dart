import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'create_hr_card_dialog.dart';
import 'hr_board_filters.dart';
import 'hr_board_provider.dart';
import 'hr_card_dialog.dart';
import 'hr_card_model.dart';

class HrBoardScreen extends ConsumerStatefulWidget {
  const HrBoardScreen({super.key});

  @override
  ConsumerState<HrBoardScreen> createState() => _HrBoardScreenState();
}

class _HrBoardScreenState extends ConsumerState<HrBoardScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showFiltersDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => HrBoardFiltersDialog(),
    );
  }

  void _navigateToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filters = ref.watch(hrBoardFiltersProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text("HR Board"),
        actions: [
          // Global search
          SizedBox(
            width: 300,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search cards...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (value) {
                  ref.read(hrBoardFiltersProvider.notifier).state =
                      filters.copyWith(query: value);
                },
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Filter button
          IconButton(
            icon: Stack(
              children: [
                const Icon(Icons.filter_list),
                if (filters.hasActiveFilters && filters.query.isEmpty)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 8,
                        minHeight: 8,
                      ),
                    ),
                  ),
              ],
            ),
            tooltip: 'Filters',
            onPressed: () {
              _showFiltersDialog(context);
            },
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Column(
        children: [
          // Active filters chip row
          if (filters.hasActiveFilters && filters.query.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              color: Colors.grey.shade100,
              child: Row(
                children: [
                  const Text('Active Filters:',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        if (filters.types.isNotEmpty)
                          for (final type in filters.types)
                            Chip(
                              label: Text(_formatType(type)),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () {
                                final newTypes = Set<String>.from(filters.types)
                                  ..remove(type);
                                ref
                                    .read(hrBoardFiltersProvider.notifier)
                                    .state = filters.copyWith(types: newTypes);
                              },
                            ),
                        if (filters.statuses.isNotEmpty)
                          for (final status in filters.statuses)
                            Chip(
                              label: Text(_formatStatus(status)),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () {
                                final newStatuses =
                                    Set<String>.from(filters.statuses)
                                      ..remove(status);
                                ref
                                        .read(hrBoardFiltersProvider.notifier)
                                        .state =
                                    filters.copyWith(statuses: newStatuses);
                              },
                            ),
                        if (filters.clubs.isNotEmpty)
                          for (final club in filters.clubs)
                            Chip(
                              label: Text(club),
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () {
                                final newClubs = Set<String>.from(filters.clubs)
                                  ..remove(club);
                                ref
                                    .read(hrBoardFiltersProvider.notifier)
                                    .state = filters.copyWith(clubs: newClubs);
                              },
                            ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      ref.read(hrBoardFiltersProvider.notifier).state =
                          filters.clear();
                    },
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Clear All'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildResponsiveBoard(screenWidth),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'hr_board_fab',
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const CreateHrCardDialog(),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text("New HR Card"),
      ),
    );
  }

  Widget _buildResponsiveBoard(double screenWidth) {
    // Define column data
    final columns = [
      {'title': 'New Hire', 'status': 'new_hire', 'color': Colors.blueGrey},
      {
        'title': 'Orientation Completed',
        'status': 'orientation_completed',
        'color': Colors.blueGrey
      },
      {
        'title': 'Pay/Department Update',
        'status': 'pay_update',
        'color': Colors.blueGrey
      },
      {'title': 'Exit', 'status': 'exit', 'color': Colors.blueGrey},
      {
        'title': 'Exit Feedback',
        'status': 'exit_feedback',
        'color': Colors.blueGrey
      },
    ];

    const minColumnWidth = 350.0; // Minimum width for readable columns
    const columnGap = 12.0;

    // Calculate how many columns can fit
    final availableWidth = screenWidth - 24; // Account for padding
    final columnsPerPage =
        (availableWidth / (minColumnWidth + columnGap)).floor().clamp(1, columns.length);

    // If all columns fit, show them without navigation
    if (columnsPerPage >= columns.length) {
      final columnWidth =
          (availableWidth - (columnGap * (columns.length - 1))) / columns.length;

      return Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < columns.length; i++) ...[
              SizedBox(
                width: columnWidth,
                child: HrBoardColumn(
                  title: columns[i]['title'] as String,
                  status: columns[i]['status'] as String,
                  color: columns[i]['color'] as Color,
                ),
              ),
              if (i < columns.length - 1) const SizedBox(width: columnGap),
            ],
          ],
        ),
      );
    }

    // Multiple pages needed - use PageView with navigation
    final totalPages = (columns.length / columnsPerPage).ceil();
    final columnWidth =
        (availableWidth - (columnGap * (columnsPerPage - 1)) - 100) / columnsPerPage; // Reserve space for arrows

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            // Update current page when user swipes
            if (notification is ScrollEndNotification) {
              setState(() {
                _currentPage = _pageController.page?.round() ?? 0;
              });
            }
            return false;
          },
          child: PageView.builder(
            controller: _pageController,
            itemCount: totalPages,
            itemBuilder: (context, pageIndex) {
              final startIndex = pageIndex * columnsPerPage;
              final endIndex = (startIndex + columnsPerPage).clamp(0, columns.length);
              final pageColumns = columns.sublist(startIndex, endIndex);

              return Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < pageColumns.length; i++) ...[
                      SizedBox(
                        width: columnWidth,
                        child: HrBoardColumn(
                          title: pageColumns[i]['title'] as String,
                          status: pageColumns[i]['status'] as String,
                          color: pageColumns[i]['color'] as Color,
                        ),
                      ),
                      if (i < pageColumns.length - 1) const SizedBox(width: columnGap),
                    ],
                  ],
                ),
              );
            },
          ),
        ),

        // Left navigation arrow
        if (_currentPage > 0)
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.chevron_left, size: 32),
                  onPressed: () => _navigateToPage(_currentPage - 1),
                  tooltip: 'Previous columns',
                ),
              ),
            ),
          ),

        // Right navigation arrow
        if (_currentPage < totalPages - 1)
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.chevron_right, size: 32),
                  onPressed: () => _navigateToPage(_currentPage + 1),
                  tooltip: 'Next columns',
                ),
              ),
            ),
          ),

        // Page indicator dots
        if (totalPages > 1)
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                totalPages,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentPage == index
                        ? Colors.blueGrey
                        : Colors.blueGrey.withOpacity(0.3),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _formatType(String type) {
    switch (type) {
      case 'new_hire':
        return 'New Hire';
      case 'rehire':
        return 'Rehire';
      case 'wage_update':
        return 'Wage Update';
      case 'tech_request':
        return 'Tech Request';
      default:
        return type;
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'new_hire':
        return 'New Hire';
      case 'orientation_completed':
        return 'Orientation Completed';
      case 'pay_update':
        return 'Pay/Department Update';
      case 'exit':
        return 'Exit';
      case 'exit_feedback':
        return 'Exit Feedback';
      default:
        return status;
    }
  }
}

class HrBoardFiltersDialog extends ConsumerStatefulWidget {
  const HrBoardFiltersDialog({super.key});

  @override
  ConsumerState<HrBoardFiltersDialog> createState() =>
      _HrBoardFiltersDialogState();
}

class _HrBoardFiltersDialogState extends ConsumerState<HrBoardFiltersDialog> {
  late Set<String> selectedTypes;
  late Set<String> selectedStatuses;
  late Set<String> selectedClubs;
  DateTime? startDate;
  DateTime? endDate;

  final List<String> availableTypes = [
    'new_hire',
    'rehire',
    'wage_update',
    'tech_request'
  ];
  final List<String> availableStatuses = [
    'new_hire',
    'orientation_completed',
    'pay_update',
    'exit',
    'exit_feedback'
  ];
  final List<String> availableClubs = [
    'Fredericksburg',
    'Stafford',
    'Spotsylvania',
    'Dahlgren'
  ];

  @override
  void initState() {
    super.initState();
    final currentFilters = ref.read(hrBoardFiltersProvider);
    selectedTypes = Set.from(currentFilters.types);
    selectedStatuses = Set.from(currentFilters.statuses);
    selectedClubs = Set.from(currentFilters.clubs);
    startDate = currentFilters.dateRangeStart;
    endDate = currentFilters.dateRangeEnd;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Filter HR Cards'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Type filters
              const Text('Card Type:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: availableTypes.map((type) {
                  return FilterChip(
                    label: Text(_formatType(type)),
                    selected: selectedTypes.contains(type),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          selectedTypes.add(type);
                        } else {
                          selectedTypes.remove(type);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Status filters
              const Text('Status:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: availableStatuses.map((status) {
                  return FilterChip(
                    label: Text(_formatStatus(status)),
                    selected: selectedStatuses.contains(status),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          selectedStatuses.add(status);
                        } else {
                          selectedStatuses.remove(status);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Club filters
              const Text('Club:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: availableClubs.map((club) {
                  return FilterChip(
                    label: Text(club),
                    selected: selectedClubs.contains(club),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          selectedClubs.add(club);
                        } else {
                          selectedClubs.remove(club);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Date range
              const Text('Date Range:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: startDate ?? DateTime.now(),
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            startDate = picked;
                          });
                        }
                      },
                      child: Text(startDate != null
                          ? 'From: ${startDate!.toLocal().toString().split(' ')[0]}'
                          : 'Start Date'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: endDate ?? DateTime.now(),
                          firstDate: startDate ?? DateTime(2020),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          setState(() {
                            endDate = picked;
                          });
                        }
                      },
                      child: Text(endDate != null
                          ? 'To: ${endDate!.toLocal().toString().split(' ')[0]}'
                          : 'End Date'),
                    ),
                  ),
                ],
              ),
              if (startDate != null || endDate != null)
                TextButton(
                  onPressed: () {
                    setState(() {
                      startDate = null;
                      endDate = null;
                    });
                  },
                  child: const Text('Clear Date Range'),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            // Clear all filters
            ref.read(hrBoardFiltersProvider.notifier).state =
                const HrBoardFilters();
            Navigator.of(context).pop();
          },
          child: const Text('Clear All'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            // Apply filters
            ref.read(hrBoardFiltersProvider.notifier).state =
                ref.read(hrBoardFiltersProvider).copyWith(
                      types: selectedTypes,
                      statuses: selectedStatuses,
                      clubs: selectedClubs,
                      dateRangeStart: startDate,
                      dateRangeEnd: endDate,
                    );
            Navigator.of(context).pop();
          },
          child: const Text('Apply'),
        ),
      ],
    );
  }

  String _formatType(String type) {
    switch (type) {
      case 'new_hire':
        return 'New Hire';
      case 'rehire':
        return 'Rehire';
      case 'wage_update':
        return 'Wage Update';
      case 'tech_request':
        return 'Tech Request';
      default:
        return type;
    }
  }

  String _formatStatus(String status) {
    switch (status) {
      case 'new_hire':
        return 'New Hire';
      case 'orientation_completed':
        return 'Orientation Completed';
      case 'pay_update':
        return 'Pay/Department Update';
      case 'exit':
        return 'Exit';
      case 'exit_feedback':
        return 'Exit Feedback';
      default:
        return status;
    }
  }
}

class HrBoardColumn extends ConsumerWidget {
  final String title;
  final String status;
  final Color color;

  const HrBoardColumn({
    super.key,
    required this.title,
    required this.status,
    required this.color,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsByStatusAsync = ref.watch(hrCardsByStatusProvider);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(12)),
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
            child: cardsByStatusAsync.when(
              data: (cardsByStatus) {
                final cards = cardsByStatus[status] ?? [];
                if (cards.isEmpty) {
                  return const Center(
                    child: Text(
                      "No cards found",
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: cards.length,
                  itemBuilder: (context, index) {
                    final card = cards[index];
                    return HrCardTile(card: card);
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

class HrCardTile extends ConsumerWidget {
  final HrCard card;

  const HrCardTile({
    super.key,
    required this.card,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Use stored employee name, fallback to lookup if not available
    final employeeName = card.employeeName ?? "New Employee";

    // Type badge color
    Color typeBadgeColor;
    String typeLabel;
    switch (card.type) {
      case 'new_hire':
        typeBadgeColor = Colors.green;
        typeLabel = 'New Hire';
        break;
      case 'rehire':
        typeBadgeColor = Colors.blue;
        typeLabel = 'Rehire';
        break;
      case 'wage_update':
        typeBadgeColor = Colors.orange;
        typeLabel = 'Wage Update';
        break;
      case 'tech_request':
        typeBadgeColor = Colors.purple;
        typeLabel = 'Tech Request';
        break;
      default:
        typeBadgeColor = Colors.grey;
        typeLabel = card.type;
    }

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        title: Text(
          employeeName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            // Type badge
            _Badge(label: typeLabel, color: typeBadgeColor),
            const SizedBox(height: 4),
            // Club and position
            if (card.club != null || card.position != null)
              Text(
                [card.club, card.position].where((e) => e != null).join(' • '),
                style: const TextStyle(fontSize: 12),
              ),
            // Effective date
            if (card.effectiveDate != null)
              Text(
                "Effective: ${card.effectiveDate}",
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            // Wage summary
            if (card.wageSummary != null && card.wageSummary!.isNotEmpty)
              Text(
                card.wageSummary!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            // Flags
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                if (card.keysIssued)
                  const _FlagChip(label: "Keys", icon: Icons.key),
                if (card.needsSignature)
                  const _FlagChip(label: "Signature", icon: Icons.edit),
                if (card.techRequest)
                  const _FlagChip(label: "Tech", icon: Icons.computer),
              ],
            ),
          ],
        ),
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => HrCardDialog(card: card),
          );
        },
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;

  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color.withOpacity(0.8),
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _FlagChip extends StatelessWidget {
  final String label;
  final IconData icon;

  const _FlagChip({required this.label, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 14, color: Colors.blueGrey.shade700),
      label: Text(
        label,
        style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade700),
      ),
      backgroundColor: Colors.blueGrey.shade100,
      padding: EdgeInsets.zero,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}
