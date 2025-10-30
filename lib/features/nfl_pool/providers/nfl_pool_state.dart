import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:equatable/equatable.dart';
import '../../../models/nfl_pool/season_model.dart';
import '../../../models/nfl_pool/week_model.dart';
import '../../../models/nfl_pool/game_model.dart';
import '../../../models/nfl_pool/pick_model.dart';
import '../../../models/nfl_pool/pool_participant_model.dart';

class NFLPoolState extends Equatable {
  final AsyncValue<Season?> activeSeason;
  final AsyncValue<Week?> currentWeek;
  final AsyncValue<List<Game>> currentGames;
  final AsyncValue<List<Pick>> userPicks;
  final AsyncValue<PoolParticipant?> userParticipant;
  final Map<String, Pick> pendingPicks;
  final AsyncValue<String?> submitPicksResult;
  final String? errorMessage;

  const NFLPoolState({
    this.activeSeason = const AsyncValue.loading(),
    this.currentWeek = const AsyncValue.loading(),
    this.currentGames = const AsyncValue.loading(),
    this.userPicks = const AsyncValue.loading(),
    this.userParticipant = const AsyncValue.loading(),
    this.pendingPicks = const {},
    this.submitPicksResult = const AsyncValue.data(null),
    this.errorMessage,
  });

  NFLPoolState copyWith({
    AsyncValue<Season?>? activeSeason,
    AsyncValue<Week?>? currentWeek,
    AsyncValue<List<Game>>? currentGames,
    AsyncValue<List<Pick>>? userPicks,
    AsyncValue<PoolParticipant?>? userParticipant,
    Map<String, Pick>? pendingPicks,
    AsyncValue<String?>? submitPicksResult,
    String? errorMessage,
  }) {
    return NFLPoolState(
      activeSeason: activeSeason ?? this.activeSeason,
      currentWeek: currentWeek ?? this.currentWeek,
      currentGames: currentGames ?? this.currentGames,
      userPicks: userPicks ?? this.userPicks,
      userParticipant: userParticipant ?? this.userParticipant,
      pendingPicks: pendingPicks ?? this.pendingPicks,
      submitPicksResult: submitPicksResult ?? this.submitPicksResult,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        activeSeason,
        currentWeek,
        currentGames,
        userPicks,
        userParticipant,
        pendingPicks,
        submitPicksResult,
        errorMessage,
      ];
}

class NFLPoolNotifier extends StateNotifier<NFLPoolState> {
  NFLPoolNotifier() : super(const NFLPoolState());

  void updateActiveSeason(AsyncValue<Season?> season) {
    state = state.copyWith(activeSeason: season);
  }

  void updateCurrentWeek(AsyncValue<Week?> week) {
    state = state.copyWith(currentWeek: week);
  }

  void updateCurrentGames(AsyncValue<List<Game>> games) {
    state = state.copyWith(currentGames: games);
  }

  void updateUserPicks(AsyncValue<List<Pick>> picks) {
    state = state.copyWith(userPicks: picks);
  }

  void updateUserParticipant(AsyncValue<PoolParticipant?> participant) {
    state = state.copyWith(userParticipant: participant);
  }

  void addPendingPick(String gameId, Pick pick) {
    final updatedPicks = Map<String, Pick>.from(state.pendingPicks);
    updatedPicks[gameId] = pick;
    state = state.copyWith(pendingPicks: updatedPicks);
  }

  void removePendingPick(String gameId) {
    final updatedPicks = Map<String, Pick>.from(state.pendingPicks);
    updatedPicks.remove(gameId);
    state = state.copyWith(pendingPicks: updatedPicks);
  }

  void clearPendingPicks() {
    state = state.copyWith(pendingPicks: {});
  }

  void updateSubmitPicksResult(AsyncValue<String?> result) {
    state = state.copyWith(submitPicksResult: result);
  }

  void setError(String? error) {
    state = state.copyWith(errorMessage: error);
  }

  void clearError() {
    state = state.copyWith(errorMessage: null);
  }
}

final nflPoolProvider = StateNotifierProvider<NFLPoolNotifier, NFLPoolState>((ref) {
  return NFLPoolNotifier();
});