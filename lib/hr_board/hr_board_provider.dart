import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/user_by_id_provider.dart';
import 'hr_board_filters.dart';
import 'hr_board_service.dart';
import 'hr_card_model.dart';

// ----- Service Provider ----- //

final hrBoardServiceProvider = Provider<HrBoardService>((ref) {
  return HrBoardService();
});

// ----- Stream Providers ----- //

/// Stream of all HR cards (last 90 days)
final hrCardsStreamProvider = StreamProvider<List<HrCard>>((ref) {
  final service = ref.watch(hrBoardServiceProvider);
  return service.watchCards();
});

/// Stream comments for a specific card
final hrCardCommentsProvider = StreamProvider.family<List<HrComment>, String>((ref, cardId) {
  final service = ref.watch(hrBoardServiceProvider);
  return service.watchComments(cardId);
});

// ----- State Providers ----- //

/// Current filter settings
final hrBoardFiltersProvider = StateProvider<HrBoardFilters>((ref) {
  return const HrBoardFilters();
});

/// Currently selected card ID (for dialog/detail view)
final selectedHrCardIdProvider = StateProvider<String?>((ref) => null);

// ----- Computed Providers ----- //

/// Filtered and searched cards based on current filter state
final filteredHrCardsProvider = Provider<AsyncValue<List<HrCard>>>((ref) {
  final cardsAsync = ref.watch(hrCardsStreamProvider);
  final filters = ref.watch(hrBoardFiltersProvider);

  return cardsAsync.whenData((cards) {
    if (!filters.hasActiveFilters) {
      return cards;
    }

    return cards.where((card) {
      // Get employee info if available for search
      String? employeeName;
      String? employeeEmail;

      if (card.employeeId != null) {
        final userAsync = ref.read(userByIdProvider(card.employeeId!));
        userAsync.whenData((user) {
          if (user != null) {
            employeeName = user.fullName;
            employeeEmail = user.email;
          }
        });
      }

      return filters.matches(card, employeeName: employeeName, employeeEmail: employeeEmail);
    }).toList();
  });
});

/// Cards grouped by status for kanban columns
final hrCardsByStatusProvider = Provider<AsyncValue<Map<String, List<HrCard>>>>((ref) {
  final filteredCardsAsync = ref.watch(filteredHrCardsProvider);

  return filteredCardsAsync.whenData((cards) {
    final grouped = <String, List<HrCard>>{
      'new_hire': [],
      'orientation_completed': [],
      'pay_update': [],
      'exit': [],
      'exit_feedback': [],
    };

    for (final card in cards) {
      grouped[card.status]?.add(card);
    }

    return grouped;
  });
});