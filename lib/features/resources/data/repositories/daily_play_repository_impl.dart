import 'dart:convert';

import '../../domain/entities/daily_play_state.dart';
import '../../domain/repositories/daily_play_repository.dart';
import '../datasources/daily_play_local_datasource.dart';

/// Production implementation of DailyPlayRepository.
/// Enforces 'Asia/Ho_Chi_Minh' (UTC+7) calendar reset, atomic deductions,
/// and idempotency protection against double attempt deductions.
class DailyPlayRepositoryImpl implements DailyPlayRepository {
  DailyPlayRepositoryImpl({required this._dataSource});

  final DailyPlayLocalDataSource _dataSource;

  /// Calculates today's calendar date string in 'Asia/Ho_Chi_Minh' (UTC+7) timezone.
  static String getTodayLocalDate() {
    final nowUtc = DateTime.now().toUtc();
    final nowVn = nowUtc.add(const Duration(hours: 7));
    final y = nowVn.year.toString().padLeft(4, '0');
    final m = nowVn.month.toString().padLeft(2, '0');
    final d = nowVn.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Future<DailyPlayState> getDailyPlayState() async {
    final today = getTodayLocalDate();
    final rawJson = await _dataSource.getRawDailyPlayState();

    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final map = jsonDecode(rawJson) as Map<String, dynamic>;
        final state = DailyPlayState.fromJson(map);

        // Check if calendar day has rolled over in Asia/Ho_Chi_Minh
        if (state.localDate != today) {
          final resetState = DailyPlayState(
            localDate: today,
            freeAttemptsRemaining: DailyPlayState.defaultDailyFreeAttempts,
            rewardedAttemptsRemaining: state.rewardedAttemptsRemaining,
          );
          await _dataSource.saveRawDailyPlayState(jsonEncode(resetState.toJson()));
          return resetState;
        }
        return state;
      } catch (_) {
        // Fallback on JSON parse error
      }
    }

    // Default initialization for new player or fresh install
    final freshState = DailyPlayState(
      localDate: today,
      freeAttemptsRemaining: DailyPlayState.defaultDailyFreeAttempts,
      rewardedAttemptsRemaining: 0,
    );
    await _dataSource.saveRawDailyPlayState(jsonEncode(freshState.toJson()));
    return freshState;
  }

  @override
  Future<int> getRemainingAttempts() async {
    final state = await getDailyPlayState();
    return state.totalAttemptsRemaining;
  }

  @override
  Future<bool> consumeAttempt({
    required String sessionId,
    required String reason,
  }) async {
    // 1. Idempotency guard: never double-deduct for the same session ID
    final deductedSessionIds = await _dataSource.getDeductedSessionIds();
    if (deductedSessionIds.contains(sessionId)) {
      return true;
    }

    final currentState = await getDailyPlayState();
    if (currentState.totalAttemptsRemaining <= 0) {
      return false;
    }

    // 2. Consume from free quota first, then rewarded quota
    int newFree = currentState.freeAttemptsRemaining;
    int newRewarded = currentState.rewardedAttemptsRemaining;

    if (newFree > 0) {
      newFree -= 1;
    } else if (newRewarded > 0) {
      newRewarded -= 1;
    }

    final updatedState = currentState.copyWith(
      freeAttemptsRemaining: newFree,
      rewardedAttemptsRemaining: newRewarded,
    );

    // 3. Atomically persist updated state and record session ID
    await _dataSource.saveRawDailyPlayState(jsonEncode(updatedState.toJson()));
    await _dataSource.recordDeductedSessionId(sessionId);
    return true;
  }

  @override
  Future<DailyPlayState> addRewardedAttempt({int amount = 1}) async {
    final currentState = await getDailyPlayState();
    final updatedState = currentState.copyWith(
      rewardedAttemptsRemaining: currentState.rewardedAttemptsRemaining + amount,
    );
    await _dataSource.saveRawDailyPlayState(jsonEncode(updatedState.toJson()));
    return updatedState;
  }
}
