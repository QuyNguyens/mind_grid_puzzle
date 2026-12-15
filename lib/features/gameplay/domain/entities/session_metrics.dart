/// Immutable snapshot of session metrics for scoring and star calculation.
class SessionMetrics {
  const SessionMetrics({
    required this.elapsedSeconds,
    required this.mistakesCount,
    required this.hintsUsed,
    required this.hasUsedHint,
    required this.hasUsedReplay,
    required this.isCompleted,
    required this.isFailed,
  });

  final int elapsedSeconds;
  final int mistakesCount;
  final int hintsUsed;
  final bool hasUsedHint;
  final bool hasUsedReplay;
  final bool isCompleted;
  final bool isFailed;

  @override
  String toString() =>
      'SessionMetrics(time: ${elapsedSeconds}s, mistakes: $mistakesCount, hints: $hintsUsed, replay: $hasUsedReplay, completed: $isCompleted, failed: $isFailed)';
}
