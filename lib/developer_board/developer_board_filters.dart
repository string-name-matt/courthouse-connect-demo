class DeveloperBoardFilters {
  final Set<String> statuses;
  final Set<String> priorities;
  final Set<String> tags;
  final Set<String> assignees;
  final DateTime? dateRangeStart;
  final DateTime? dateRangeEnd;
  final String query;

  const DeveloperBoardFilters({
    this.statuses = const {},
    this.priorities = const {},
    this.tags = const {},
    this.assignees = const {},
    this.dateRangeStart,
    this.dateRangeEnd,
    this.query = '',
  });

  bool get hasActiveFilters =>
      statuses.isNotEmpty ||
      priorities.isNotEmpty ||
      tags.isNotEmpty ||
      assignees.isNotEmpty ||
      dateRangeStart != null ||
      dateRangeEnd != null ||
      query.isNotEmpty;

  DeveloperBoardFilters copyWith({
    Set<String>? statuses,
    Set<String>? priorities,
    Set<String>? tags,
    Set<String>? assignees,
    DateTime? Function()? dateRangeStart,
    DateTime? Function()? dateRangeEnd,
    String? query,
  }) {
    return DeveloperBoardFilters(
      statuses: statuses ?? this.statuses,
      priorities: priorities ?? this.priorities,
      tags: tags ?? this.tags,
      assignees: assignees ?? this.assignees,
      dateRangeStart:
          dateRangeStart != null ? dateRangeStart() : this.dateRangeStart,
      dateRangeEnd: dateRangeEnd != null ? dateRangeEnd() : this.dateRangeEnd,
      query: query ?? this.query,
    );
  }

  DeveloperBoardFilters clear() => const DeveloperBoardFilters();

  bool matches(
    dynamic task, {
    List<String>? searchIndex,
  }) {
    if (task == null) return false;

    if (statuses.isNotEmpty && !statuses.contains(task.status)) {
      return false;
    }
    if (priorities.isNotEmpty && !priorities.contains(task.priority)) {
      return false;
    }
    if (tags.isNotEmpty && task.tags.isNotEmpty) {
      final matchesTag = task.tags
          .map((tag) => tag.toLowerCase())
          .any(tags.contains);
      if (!matchesTag) return false;
    } else if (tags.isNotEmpty && task.tags.isEmpty) {
      return false;
    }

    if (assignees.isNotEmpty && task.assignees.isNotEmpty) {
      final matchesAssignee = task.assignees
          .map((assignee) => assignee.toLowerCase())
          .any(assignees.contains);
      if (!matchesAssignee) return false;
    } else if (assignees.isNotEmpty && task.assignees.isEmpty) {
      return false;
    }

    if (dateRangeStart != null && task.dueDate != null) {
      if (task.dueDate!.isBefore(dateRangeStart!)) {
        return false;
      }
    }

    if (dateRangeEnd != null && task.dueDate != null) {
      if (task.dueDate!.isAfter(dateRangeEnd!)) {
        return false;
      }
    }

    if (query.isNotEmpty) {
      final lowerQuery = query.toLowerCase();
      final matchesQuery = (searchIndex ?? task.searchIndex).any((term) {
        return term.toLowerCase().contains(lowerQuery);
      });

      if (!matchesQuery) {
        if (!task.title.toLowerCase().contains(lowerQuery) &&
            !task.description.toLowerCase().contains(lowerQuery) &&
            !(task.relatedTicket ?? '').toLowerCase().contains(lowerQuery)) {
          return false;
        }
      }
    }

    return true;
  }
}
