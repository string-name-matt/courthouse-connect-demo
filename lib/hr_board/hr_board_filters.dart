import 'hr_card_model.dart';

/// Filter criteria for HR Board cards
class HrBoardFilters {
  final String query; // Global search query
  final Set<String> types; // Filter by card type
  final Set<String> statuses; // Filter by status
  final Set<String> clubs; // Filter by club
  final DateTime? dateRangeStart;
  final DateTime? dateRangeEnd;
  final Set<String> assignees; // Filter by assigned user IDs

  const HrBoardFilters({
    this.query = '',
    this.types = const {},
    this.statuses = const {},
    this.clubs = const {},
    this.dateRangeStart,
    this.dateRangeEnd,
    this.assignees = const {},
  });

  /// Check if any filters are active
  bool get hasActiveFilters =>
      query.isNotEmpty ||
      types.isNotEmpty ||
      statuses.isNotEmpty ||
      clubs.isNotEmpty ||
      dateRangeStart != null ||
      dateRangeEnd != null ||
      assignees.isNotEmpty;

  /// Clear all filters
  HrBoardFilters clear() => const HrBoardFilters();

  HrBoardFilters copyWith({
    String? query,
    Set<String>? types,
    Set<String>? statuses,
    Set<String>? clubs,
    DateTime? dateRangeStart,
    DateTime? dateRangeEnd,
    Set<String>? assignees,
    bool clearDateRange = false,
  }) {
    return HrBoardFilters(
      query: query ?? this.query,
      types: types ?? this.types,
      statuses: statuses ?? this.statuses,
      clubs: clubs ?? this.clubs,
      dateRangeStart: clearDateRange ? null : (dateRangeStart ?? this.dateRangeStart),
      dateRangeEnd: clearDateRange ? null : (dateRangeEnd ?? this.dateRangeEnd),
      assignees: assignees ?? this.assignees,
    );
  }

  /// Check if a card matches the current filters
  bool matches(HrCard card, {String? employeeName, String? employeeEmail}) {
    // Query search across multiple fields (case-insensitive)
    if (query.isNotEmpty) {
      final q = query.toLowerCase();
      final searchable = [
        employeeName?.toLowerCase() ?? '',
        employeeEmail?.toLowerCase() ?? '',
        card.position?.toLowerCase() ?? '',
        card.club?.toLowerCase() ?? '',
        card.wageSummary?.toLowerCase() ?? '',
        card.supervisorEmail?.toLowerCase() ?? '',
        card.notes?.toLowerCase() ?? '',
        ...card.searchIndex,
      ];

      if (!searchable.any((field) => field.contains(q))) {
        return false;
      }
    }

    // Type filter
    if (types.isNotEmpty && !types.contains(card.type)) {
      return false;
    }

    // Status filter
    if (statuses.isNotEmpty && !statuses.contains(card.status)) {
      return false;
    }

    // Club filter
    if (clubs.isNotEmpty && (card.club == null || !clubs.contains(card.club))) {
      return false;
    }

    // Date range filter
    if (dateRangeStart != null && card.createdAt.isBefore(dateRangeStart!)) {
      return false;
    }
    if (dateRangeEnd != null && card.createdAt.isAfter(dateRangeEnd!)) {
      return false;
    }

    // Assignee filter
    if (assignees.isNotEmpty) {
      final hasMatch = card.assignees.any((assignee) => assignees.contains(assignee));
      if (!hasMatch) return false;
    }

    return true;
  }
}