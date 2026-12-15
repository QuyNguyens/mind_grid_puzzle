/// Immutable representation of the player's saved progress for a single campaign level.
class LevelProgress {
  const LevelProgress({
    required this.levelId,
    required this.isUnlocked,
    required this.isCompleted,
    this.bestStars = 0,
    this.bestTimeSeconds,
  }) : assert(bestStars >= 0 && bestStars <= 3, 'bestStars must be between 0 and 3');

  final String levelId;
  final bool isUnlocked;
  final bool isCompleted;
  final int bestStars;
  final int? bestTimeSeconds;

  LevelProgress copyWith({
    String? levelId,
    bool? isUnlocked,
    bool? isCompleted,
    int? bestStars,
    int? bestTimeSeconds,
    bool clearBestTime = false,
  }) {
    return LevelProgress(
      levelId: levelId ?? this.levelId,
      isUnlocked: isUnlocked ?? this.isUnlocked,
      isCompleted: isCompleted ?? this.isCompleted,
      bestStars: bestStars ?? this.bestStars,
      bestTimeSeconds: clearBestTime ? null : (bestTimeSeconds ?? this.bestTimeSeconds),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LevelProgress &&
        other.levelId == levelId &&
        other.isUnlocked == isUnlocked &&
        other.isCompleted == isCompleted &&
        other.bestStars == bestStars &&
        other.bestTimeSeconds == bestTimeSeconds;
  }

  @override
  int get hashCode => Object.hash(levelId, isUnlocked, isCompleted, bestStars, bestTimeSeconds);
}
