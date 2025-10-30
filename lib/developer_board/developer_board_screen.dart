import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'create_developer_task_dialog.dart';
import 'developer_board_filters.dart';
import 'developer_board_provider.dart';
import 'developer_task_dialog.dart';
import 'developer_task_model.dart';

class DeveloperBoardScreen extends ConsumerStatefulWidget {
  const DeveloperBoardScreen({super.key});

  @override
  ConsumerState<DeveloperBoardScreen> createState() => _DeveloperBoardScreenState();
}

class _DeveloperBoardScreenState extends ConsumerState<DeveloperBoardScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _showFiltersDialog() {
    showDialog(
      context: context,
      builder: (_) => const DeveloperBoardFiltersDialog(),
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
    final filters = ref.watch(developerBoardFiltersProvider);
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer Board'),
        actions: [
          SizedBox(
            width: 320,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search tasks, tags, tickets...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (value) {
                  ref.read(developerBoardFiltersProvider.notifier).state =
                      filters.copyWith(query: value.trim());
                },
              ),
            ),
          ),
          IconButton(
            tooltip: 'Filters',
            onPressed: _showFiltersDialog,
            icon: Stack(
              children: [
                const Icon(Icons.filter_list),
                if (filters.hasActiveFilters && filters.query.isEmpty)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Column(
        children: [
          if ((filters.hasActiveFilters && filters.query.isEmpty) ||
              (filters.dateRangeStart != null || filters.dateRangeEnd != null))
            Container(
              width: double.infinity,
              color: Colors.blueGrey.withOpacity(0.04),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Active filters:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  ...filters.statuses
                      .map((status) => _ActiveFilterChip(
                            label: _formatStatus(status),
                            onDeleted: () {
                              final newStatuses = Set<String>.from(filters.statuses)
                                ..remove(status);
                              ref.read(developerBoardFiltersProvider.notifier).state =
                                  filters.copyWith(statuses: newStatuses);
                            },
                          )),
                  ...filters.priorities
                      .map((priority) => _ActiveFilterChip(
                            label: _formatPriority(priority),
                            onDeleted: () {
                              final newPriorities = Set<String>.from(filters.priorities)
                                ..remove(priority);
                              ref.read(developerBoardFiltersProvider.notifier).state =
                                  filters.copyWith(priorities: newPriorities);
                            },
                          )),
          ...filters.tags.map((tag) => _ActiveFilterChip(
                label: _formatFilterLabel(tag),
                onDeleted: () {
                  final newTags = Set<String>.from(filters.tags)..remove(tag);
                  ref.read(developerBoardFiltersProvider.notifier).state =
                      filters.copyWith(tags: newTags);
                },
              )),
          ...filters.assignees.map((assignee) => _ActiveFilterChip(
                label: _formatFilterLabel(assignee),
                onDeleted: () {
                  final newAssignees = Set<String>.from(filters.assignees)
                    ..remove(assignee);
                  ref
                              .read(developerBoardFiltersProvider.notifier)
                              .state = filters.copyWith(assignees: newAssignees);
                        },
                      )),
                  if (filters.dateRangeStart != null)
                    _ActiveFilterChip(
                      label:
                          'Due after ${DateFormat('MMM d').format(filters.dateRangeStart!)}',
                      onDeleted: () {
                        ref.read(developerBoardFiltersProvider.notifier).state = filters
                            .copyWith(dateRangeStart: () => null);
                      },
                    ),
                  if (filters.dateRangeEnd != null)
                    _ActiveFilterChip(
                      label:
                          'Due before ${DateFormat('MMM d').format(filters.dateRangeEnd!)}',
                      onDeleted: () {
                        ref.read(developerBoardFiltersProvider.notifier).state =
                            filters.copyWith(dateRangeEnd: () => null);
                      },
                    ),
                  TextButton.icon(
                    onPressed: () {
                      ref.read(developerBoardFiltersProvider.notifier).state =
                          filters.clear();
                    },
                    icon: const Icon(Icons.clear_all),
                    label: const Text('Clear all'),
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
        heroTag: 'developer_board_fab',
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const CreateDeveloperTaskDialog(),
          );
        },
        icon: const Icon(Icons.add_task),
        label: const Text('New task'),
      ),
    );
  }

  Widget _buildResponsiveBoard(double screenWidth) {
    final columns = [
      {
        'title': 'Backlog',
        'status': 'backlog',
        'color': Colors.blueGrey.shade600,
      },
      {
        'title': 'In Progress',
        'status': 'in_progress',
        'color': Colors.blue.shade600,
      },
      {
        'title': 'Code Review',
        'status': 'review',
        'color': Colors.orange.shade700,
      },
      {
        'title': 'QA Testing',
        'status': 'qa',
        'color': Colors.teal.shade600,
      },
      {
        'title': 'Blocked',
        'status': 'blocked',
        'color': Colors.red.shade600,
      },
      {
        'title': 'Done',
        'status': 'done',
        'color': Colors.green.shade600,
      },
    ];

    const minColumnWidth = 340.0;
    const columnGap = 12.0;
    final availableWidth = screenWidth - 24;
    final columnsPerPage =
        (availableWidth / (minColumnWidth + columnGap)).floor().clamp(1, columns.length);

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
                child: DeveloperBoardColumn(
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

    final totalPages = (columns.length / columnsPerPage).ceil();
    final columnWidth = (availableWidth - (columnGap * (columnsPerPage - 1)) - 100) /
        columnsPerPage;

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < pageColumns.length; i++) ...[
                      SizedBox(
                        width: columnWidth,
                        child: DeveloperBoardColumn(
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
        if (_currentPage > 0)
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _NavigationButton(
                icon: Icons.chevron_left,
                onPressed: () => _navigateToPage(_currentPage - 1),
              ),
            ),
          ),
        if (_currentPage < totalPages - 1)
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: _NavigationButton(
                icon: Icons.chevron_right,
                onPressed: () => _navigateToPage(_currentPage + 1),
              ),
            ),
          ),
        if (totalPages > 1)
          Positioned(
            bottom: 12,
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

  static String _formatStatus(String status) {
    switch (status) {
      case 'backlog':
        return 'Backlog';
      case 'in_progress':
        return 'In Progress';
      case 'review':
        return 'Code Review';
      case 'qa':
        return 'QA Testing';
      case 'blocked':
        return 'Blocked';
      case 'done':
        return 'Done';
      default:
        return status;
    }
  }

  static String _formatPriority(String priority) {
    switch (priority) {
      case 'low':
        return 'Low';
      case 'medium':
        return 'Medium';
      case 'high':
        return 'High';
      case 'critical':
        return 'Critical';
      default:
        return priority;
    }
  }

  String _formatFilterLabel(String value) {
    if (value.isEmpty) return value;
    return value
        .split(RegExp(r'\s+'))
        .where((element) => element.isNotEmpty)
        .map((word) =>
            word[0].toUpperCase() + (word.length > 1 ? word.substring(1) : ''))
        .join(' ');
  }
}

class DeveloperBoardColumn extends ConsumerWidget {
  final String title;
  final String status;
  final Color color;

  const DeveloperBoardColumn({
    super.key,
    required this.title,
    required this.status,
    required this.color,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasksByStatusAsync = ref.watch(developerTasksByStatusProvider);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: tasksByStatusAsync.when(
              data: (tasksByStatus) {
                final tasks = tasksByStatus[status] ?? [];
                if (tasks.isEmpty) {
                  return const Center(
                    child: Text(
                      'No tasks yet',
                      style: TextStyle(color: Colors.grey),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    return DeveloperTaskTile(task: tasks[index]);
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(child: Text('Error: $error')),
            ),
          ),
        ],
      ),
    );
  }
}

class DeveloperTaskTile extends ConsumerWidget {
  final DeveloperTask task;

  const DeveloperTaskTile({super.key, required this.task});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final dueDate = task.dueDate;
    final isOverdue = dueDate != null && dueDate.isBefore(DateTime.now());
    final dueSoon =
        dueDate != null && !isOverdue && dueDate.difference(DateTime.now()).inDays <= 3;

    return InkWell(
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => DeveloperTaskDialog(task: task),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      task.title,
                      style: GoogleFonts.roboto(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: Colors.blueGrey.shade900,
                      ),
                    ),
                  ),
                  _PriorityPill(priority: task.priority),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                task.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.roboto(
                  fontSize: 13,
                  height: 1.4,
                  color: Colors.blueGrey.shade600,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (dueDate != null)
                    Chip(
                      backgroundColor: isOverdue
                          ? Colors.red.shade50
                          : (dueSoon
                              ? Colors.orange.shade50
                              : Colors.blueGrey.shade50),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 14,
                            color: isOverdue
                                ? Colors.red
                                : (dueSoon ? Colors.orange : Colors.blueGrey),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            DateFormat('MMM d').format(dueDate),
                            style: TextStyle(
                              color: isOverdue
                                  ? Colors.red
                                  : (dueSoon ? Colors.orange : Colors.blueGrey),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (task.tags.isNotEmpty)
                    ...task.tags.take(3).map(
                      (tag) => Chip(
                        label: Text(tag),
                        backgroundColor: Colors.blueGrey.shade50,
                      ),
                    ),
                  if (task.tags.length > 3)
                    Chip(
                      label: Text('+${task.tags.length - 3} more'),
                      backgroundColor: Colors.blueGrey.shade50,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.person_outline, size: 16, color: theme.primaryColor),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      task.assignees.isNotEmpty
                          ? task.assignees.join(', ')
                          : 'Unassigned',
                      style: GoogleFonts.roboto(
                        fontSize: 12,
                        color: Colors.blueGrey.shade500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Comments',
                    child: Row(
                      children: [
                        const Icon(Icons.chat_bubble_outline,
                            size: 16, color: Colors.blueGrey),
                        const SizedBox(width: 4),
                        Text('${task.commentCount}',
                            style: const TextStyle(color: Colors.blueGrey)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Tooltip(
                    message: 'Status changes',
                    child: Row(
                      children: [
                        const Icon(Icons.history, size: 16, color: Colors.blueGrey),
                        const SizedBox(width: 4),
                        Text('${task.activityCount}',
                            style: const TextStyle(color: Colors.blueGrey)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PriorityPill extends StatelessWidget {
  final String priority;

  const _PriorityPill({required this.priority});

  Color get _color {
    switch (priority) {
      case 'low':
        return Colors.blueGrey.shade200;
      case 'medium':
        return Colors.blueGrey.shade400;
      case 'high':
        return Colors.deepOrangeAccent;
      case 'critical':
        return Colors.redAccent;
      default:
        return Colors.blueGrey;
    }
  }

  String get _label {
    switch (priority) {
      case 'low':
        return 'Low';
      case 'medium':
        return 'Medium';
      case 'high':
        return 'High';
      case 'critical':
        return 'Critical';
      default:
        return priority;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: _color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}

class _NavigationButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _NavigationButton({
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
        icon: Icon(icon, size: 30),
        onPressed: onPressed,
      ),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onDeleted;

  const _ActiveFilterChip({
    required this.label,
    required this.onDeleted,
  });

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label),
      deleteIcon: const Icon(Icons.close, size: 16),
      onDeleted: onDeleted,
    );
  }
}

class DeveloperBoardFiltersDialog extends ConsumerStatefulWidget {
  const DeveloperBoardFiltersDialog({super.key});

  @override
  ConsumerState<DeveloperBoardFiltersDialog> createState() =>
      _DeveloperBoardFiltersDialogState();
}

class _DeveloperBoardFiltersDialogState
    extends ConsumerState<DeveloperBoardFiltersDialog> {
  late Set<String> selectedStatuses;
  late Set<String> selectedPriorities;
  late Set<String> selectedTags;
  late Set<String> selectedAssignees;
  DateTime? startDate;
  DateTime? endDate;

  final List<String> statusOptions = const [
    'backlog',
    'in_progress',
    'review',
    'qa',
    'blocked',
    'done',
  ];

  final List<String> priorityOptions = const [
    'low',
    'medium',
    'high',
    'critical',
  ];

  @override
  void initState() {
    super.initState();
    final filters = ref.read(developerBoardFiltersProvider);
    selectedStatuses = Set<String>.from(filters.statuses);
    selectedPriorities = Set<String>.from(filters.priorities);
    selectedTags = filters.tags.map((tag) => tag.toLowerCase()).toSet();
    selectedAssignees =
        filters.assignees.map((assignee) => assignee.toLowerCase()).toSet();
    startDate = filters.dateRangeStart;
    endDate = filters.dateRangeEnd;
  }

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(developerTasksStreamProvider);

    final tagOptions = <String, String>{};
    final assigneeOptions = <String, String>{};

    tasksAsync.whenData((tasks) {
      for (final task in tasks) {
        for (final tag in task.tags) {
          final normalized = tag.toLowerCase();
          if (normalized.isNotEmpty) {
            tagOptions.putIfAbsent(normalized, () => tag);
          }
        }
        for (final assignee in task.assignees) {
          final normalized = assignee.toLowerCase();
          if (normalized.isNotEmpty) {
            assigneeOptions.putIfAbsent(normalized, () => assignee);
          }
        }
      }
    });

    return AlertDialog(
      title: const Text('Filter development tasks'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 420,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Status', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: statusOptions.map((status) {
                  final selected = selectedStatuses.contains(status);
                  return FilterChip(
                    label: Text(_DeveloperBoardScreenState._formatStatus(status)),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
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
              const Text('Priority', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: priorityOptions.map((priority) {
                  final selected = selectedPriorities.contains(priority);
                  return FilterChip(
                    label:
                        Text(_DeveloperBoardScreenState._formatPriority(priority)),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          selectedPriorities.add(priority);
                        } else {
                          selectedPriorities.remove(priority);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Tags', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: tagOptions.entries.map((entry) {
                  final selected = selectedTags.contains(entry.key);
                  return FilterChip(
                    label: Text(entry.value),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          selectedTags.add(entry.key);
                        } else {
                          selectedTags.remove(entry.key);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Assignees', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: assigneeOptions.entries.map((entry) {
                  final selected = selectedAssignees.contains(entry.key);
                  return FilterChip(
                    label: Text(entry.value),
                    selected: selected,
                    onSelected: (value) {
                      setState(() {
                        if (value) {
                          selectedAssignees.add(entry.key);
                        } else {
                          selectedAssignees.remove(entry.key);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text('Target date', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _DatePickerField(
                      label: 'From',
                      selectedDate: startDate,
                      onDateSelected: (value) => setState(() => startDate = value),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DatePickerField(
                      label: 'To',
                      selectedDate: endDate,
                      onDateSelected: (value) => setState(() => endDate = value),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final current = ref.read(developerBoardFiltersProvider);
            ref.read(developerBoardFiltersProvider.notifier).state = current.copyWith(
                      statuses: selectedStatuses,
                      priorities: selectedPriorities,
                      tags: selectedTags,
                      assignees: selectedAssignees,
                      dateRangeStart: () => startDate,
                      dateRangeEnd: () => endDate,
                    );
            Navigator.of(context).pop();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blueGrey,
            foregroundColor: Colors.white,
          ),
          child: const Text('Apply filters'),
        ),
      ],
    );
  }
}

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? selectedDate;
  final ValueChanged<DateTime?> onDateSelected;

  const _DatePickerField({
    required this.label,
    required this.selectedDate,
    required this.onDateSelected,
  });

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 730)),
    );
    onDateSelected(picked);
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _pickDate(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          suffixIcon: selectedDate != null
              ? IconButton(
                  onPressed: () => onDateSelected(null),
                  icon: const Icon(Icons.clear),
                )
              : const Icon(Icons.calendar_today),
        ),
        child: Text(
          selectedDate != null
              ? DateFormat('MMM d, yyyy').format(selectedDate!)
              : 'Any',
        ),
      ),
    );
  }
}
