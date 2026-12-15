import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/locale_notifier.dart';
import '../data/datasources/daily_play_local_datasource.dart';
import '../data/datasources/level_resource_local_datasource.dart';
import '../data/repositories/daily_play_repository_impl.dart';
import '../data/repositories/level_resource_repository_impl.dart';
import '../domain/entities/consume_results.dart';
import '../domain/entities/daily_play_state.dart';
import '../domain/entities/level_resource_state.dart';
import '../domain/repositories/daily_play_repository.dart';
import '../domain/repositories/level_resource_repository.dart';

/// Provider for DailyPlayLocalDataSource.
final dailyPlayLocalDataSourceProvider =
    Provider<DailyPlayLocalDataSource>((ref) {
  try {
    final prefs = ref.watch(sharedPreferencesProvider);
    return DailyPlayLocalDataSourceImpl(preferences: prefs);
  } catch (_) {
    return DailyPlayLocalDataSourceImpl();
  }
});

/// Provider for LevelResourceLocalDataSource.
final levelResourceLocalDataSourceProvider =
    Provider<LevelResourceLocalDataSource>((ref) {
  try {
    final prefs = ref.watch(sharedPreferencesProvider);
    return LevelResourceLocalDataSourceImpl(preferences: prefs);
  } catch (_) {
    return LevelResourceLocalDataSourceImpl();
  }
});

/// Provider for DailyPlayRepository.
final dailyPlayRepositoryProvider = Provider<DailyPlayRepository>((ref) {
  final dataSource = ref.watch(dailyPlayLocalDataSourceProvider);
  return DailyPlayRepositoryImpl(dataSource: dataSource);
});

/// Provider for LevelResourceRepository.
final levelResourceRepositoryProvider =
    Provider<LevelResourceRepository>((ref) {
  final dataSource = ref.watch(levelResourceLocalDataSourceProvider);
  return LevelResourceRepositoryImpl(dataSource: dataSource);
});

/// Riverpod 3 Notifier managing reactive Daily Play attempts state.
class DailyPlayNotifier extends Notifier<DailyPlayState> {
  late final DailyPlayRepository _repository;

  @override
  DailyPlayState build() {
    _repository = ref.watch(dailyPlayRepositoryProvider);
    Future.microtask(() => refresh());
    return DailyPlayState(
      localDate: DailyPlayRepositoryImpl.getTodayLocalDate(),
      freeAttemptsRemaining: DailyPlayState.defaultDailyFreeAttempts,
    );
  }

  /// Synchronizes daily play state with repository and handles daily resets.
  Future<DailyPlayState> refresh() async {
    final state_ = await _repository.getDailyPlayState();
    state = state_;
    return state_;
  }

  /// Consumes 1 play attempt with idempotency guard.
  Future<bool> consumeAttempt({
    required String sessionId,
    required String reason,
  }) async {
    final success = await _repository.consumeAttempt(
      sessionId: sessionId,
      reason: reason,
    );
    await refresh();
    return success;
  }

  /// Adds rewarded play attempts upon verified ad completion.
  Future<DailyPlayState> addRewardedAttempt({int amount = 1}) async {
    final updated = await _repository.addRewardedAttempt(amount: amount);
    state = updated;
    return updated;
  }
}

/// Provider for DailyPlayNotifier exposing live attempts remaining.
final dailyPlayNotifierProvider =
    NotifierProvider<DailyPlayNotifier, DailyPlayState>(
  DailyPlayNotifier.new,
);

/// Family Notifier for tracking reactive level resource states (hints/replays).
class LevelResourceNotifier extends Notifier<LevelResourceState> {
  LevelResourceNotifier(this.levelId);

  final String levelId;
  late final LevelResourceRepository _repository;

  @override
  LevelResourceState build() {
    _repository = ref.watch(levelResourceRepositoryProvider);
    Future.microtask(() => refresh());
    return LevelResourceState(levelId: levelId);
  }

  Future<LevelResourceState> refresh() async {
    final state_ = await _repository.getResourceState(levelId);
    state = state_;
    return state_;
  }

  Future<HintConsumeResult> consumeHint() async {
    final result = await _repository.consumeHint(levelId);
    if (result.isConsumed) {
      await refresh();
    }
    return result;
  }

  Future<ReplayConsumeResult> consumeReplay() async {
    final result = await _repository.consumeReplay(levelId);
    if (result.isConsumed) {
      await refresh();
    }
    return result;
  }

  Future<LevelResourceState> addRewardedHintCredit({int amount = 1}) async {
    final updated =
        await _repository.addRewardedHintCredit(levelId, amount: amount);
    state = updated;
    return updated;
  }

  Future<LevelResourceState> addRewardedReplayCredit({int amount = 1}) async {
    final updated =
        await _repository.addRewardedReplayCredit(levelId, amount: amount);
    state = updated;
    return updated;
  }

  Future<LevelResourceState> recordShieldRevival() async {
    final updated = await _repository.recordShieldRevival(levelId);
    state = updated;
    return updated;
  }
}

/// Provider family for reactive level resource state.
final levelResourceNotifierProvider =
    NotifierProvider.family<LevelResourceNotifier, LevelResourceState, String>(
  (arg) => LevelResourceNotifier(arg),
);
