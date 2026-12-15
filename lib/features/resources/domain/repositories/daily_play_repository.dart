import '../entities/daily_play_state.dart';

/// Clean Architecture domain repository managing daily play attempts.
abstract class DailyPlayRepository {
  /// Retrieves current daily play state, automatically performing calendar reset
  /// if a new day has begun in 'Asia/Ho_Chi_Minh' (UTC+7).
  Future<DailyPlayState> getDailyPlayState();

  /// Returns live count of available attempts (free + rewarded).
  Future<int> getRemainingAttempts();

  /// Atomically consumes 1 daily play attempt.
  ///
  /// Guarantees idempotency via [sessionId]: if [sessionId] has already been
  /// deducted (e.g. repeated callback or terminal commit retry), deduction is skipped
  /// and returns `true`.
  /// Returns `true` if an attempt was available and deducted (or already deducted),
  /// or `false` if zero attempts remain.
  Future<bool> consumeAttempt({
    required String sessionId,
    required String reason,
  });

  /// Grants [amount] additional rewarded play attempts upon verified ad completion.
  Future<DailyPlayState> addRewardedAttempt({int amount = 1});
}
