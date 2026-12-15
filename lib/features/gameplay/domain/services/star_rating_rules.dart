import '../entities/session_metrics.dart';

/// Evaluates star rating achieved in a MindGrid session based on official GDD Section 3.I rules:
/// - 3 stars: zero mistakes, no Hint, no Replay, within Gold time.
/// - 2 stars: within Silver time, or within Gold time with 1 mistake.
/// - 1 star: successful completion without qualifying for 2 stars.
/// - Hint usage caps the result at 2 stars.
/// - Replay usage caps the result at 2 stars.
/// - Using both Hint and Replay caps the result at 1 star.
/// - 1 mistake caps the result at 2 stars.
/// - 2 or more mistakes cap the result at 1 star.
/// - Failed sessions receive 0 stars.
class StarRatingRules {
  const StarRatingRules._();

  /// Calculates stars earned for completed session.
  ///
  /// [metrics]: Snapshot of the game session metrics.
  /// [goldTimeSeconds]: Target time threshold for 3-star rating.
  /// [silverTimeSeconds]: Target time threshold for 2-star rating.
  static int calculateStars({
    required SessionMetrics metrics,
    required int goldTimeSeconds,
    required int silverTimeSeconds,
  }) {
    // Rule: Failed sessions receive 0 stars
    if (!metrics.isCompleted || metrics.isFailed) {
      return 0;
    }

    // Determine initial star tier based on elapsed time
    int rawStars;
    if (metrics.elapsedSeconds <= goldTimeSeconds) {
      rawStars = 3;
    } else if (metrics.elapsedSeconds <= silverTimeSeconds) {
      rawStars = 2;
    } else {
      rawStars = 1;
    }

    // Determine maximum allowed cap based on penalties
    int cap = 3;

    // Rule: 2 or more mistakes cap the result at 1 star
    // Rule: 1 mistake caps the result at 2 stars
    if (metrics.mistakesCount >= 2) {
      cap = cap < 1 ? cap : 1;
    } else if (metrics.mistakesCount == 1) {
      cap = cap < 2 ? cap : 2;
    }

    // Rule: Hint usage caps the result at 2 stars
    if (metrics.hasUsedHint) {
      cap = cap < 2 ? cap : 2;
    }

    // Rule: Replay usage caps the result at 2 stars
    if (metrics.hasUsedReplay) {
      cap = cap < 2 ? cap : 2;
    }

    // Rule: Using both Hint and Replay caps result at 1 star
    if (metrics.hasUsedHint && metrics.hasUsedReplay) {
      cap = cap < 1 ? cap : 1;
    }

    final finalStars = rawStars > cap ? cap : rawStars;

    // A completed session always awards at least 1 star
    return finalStars < 1 ? 1 : finalStars;
  }
}
