import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'developer_board_filters.dart';
import 'developer_board_service.dart';
import 'developer_task_model.dart';

final developerBoardServiceProvider = Provider<DeveloperBoardService>((ref) {
  return DeveloperBoardService();
});

final developerTasksStreamProvider =
    StreamProvider<List<DeveloperTask>>((ref) {
  final service = ref.watch(developerBoardServiceProvider);
  return service.watchTasks();
});

final developerTaskCommentsProvider =
    StreamProvider.family<List<DeveloperComment>, String>((ref, taskId) {
  final service = ref.watch(developerBoardServiceProvider);
  return service.watchComments(taskId);
});

final developerBoardFiltersProvider =
    StateProvider<DeveloperBoardFilters>((ref) {
  return const DeveloperBoardFilters();
});

final selectedDeveloperTaskIdProvider = StateProvider<String?>((ref) => null);

final filteredDeveloperTasksProvider =
    Provider<AsyncValue<List<DeveloperTask>>>((ref) {
  final tasksAsync = ref.watch(developerTasksStreamProvider);
  final filters = ref.watch(developerBoardFiltersProvider);

  return tasksAsync.whenData((tasks) {
    if (!filters.hasActiveFilters) {
      return tasks;
    }

    return tasks.where((task) {
      final searchIndex = <String>{...task.searchIndex};
      searchIndex.add(task.title.toLowerCase());
      searchIndex.add(task.description.toLowerCase());
      if (task.relatedTicket != null) {
        searchIndex.add(task.relatedTicket!.toLowerCase());
      }
      for (final tag in task.tags) {
        searchIndex.add(tag.toLowerCase());
      }
      for (final assignee in task.assignees) {
        searchIndex.add(assignee.toLowerCase());
      }

      return filters.matches(task, searchIndex: searchIndex.toList());
    }).toList();
  });
});

final developerTasksByStatusProvider =
    Provider<AsyncValue<Map<String, List<DeveloperTask>>>>((ref) {
  final filteredTasksAsync = ref.watch(filteredDeveloperTasksProvider);

  return filteredTasksAsync.whenData((tasks) {
    final grouped = <String, List<DeveloperTask>>{
      'backlog': [],
      'in_progress': [],
      'review': [],
      'qa': [],
      'blocked': [],
      'done': [],
    };

    for (final task in tasks) {
      grouped.putIfAbsent(task.status, () => []);
      grouped[task.status]!.add(task);
    }

    return grouped;
  });
});
