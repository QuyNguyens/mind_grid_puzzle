import 'level_progress.dart';

/// Immutable aggregate of all campaign levels progress.
class CampaignProgress {
  const CampaignProgress({
    required this.levels,
    required this.highestUnlockedLevelId,
  });

  /// Map of levelId -> LevelProgress.
  final Map<String, LevelProgress> levels;

  /// Identifier of the highest level unlocked so far (e.g. 'c1_l01').
  final String highestUnlockedLevelId;

  /// Total stars earned across all levels.
  int get totalStars =>
      levels.values.fold(0, (sum, lp) => sum + lp.bestStars);

  /// Total number of completed levels.
  int get completedLevelsCount =>
      levels.values.where((lp) => lp.isCompleted).length;

  /// Checks if a level is unlocked.
  bool isLevelUnlocked(String levelId) =>
      levels[levelId]?.isUnlocked ?? (levelId == 'c1_l01');

  /// Gets progress for a specific level.
  LevelProgress getLevelProgress(String levelId) {
    return levels[levelId] ??
        LevelProgress(
          levelId: levelId,
          isUnlocked: levelId == 'c1_l01',
          isCompleted: false,
          bestStars: 0,
        );
  }

  /// Calculates next linear level ID (e.g., c1_l01 -> c1_l02, c1_l20 -> c2_l01).
  static String? getNextLevelId(String currentLevelId) {
    final match = RegExp(r'^c(\d+)_l(\d+)$').firstMatch(currentLevelId);
    if (match == null) return null;

    int chapter = int.parse(match.group(1)!);
    int level = int.parse(match.group(2)!);

    if (level < 20) {
      final nextL = (level + 1).toString().padLeft(2, '0');
      return 'c${chapter}_l$nextL';
    } else if (chapter < 5) {
      return 'c${chapter + 1}_l01';
    }
    return null; // All 100 levels finished
  }

  /// Creates a default initial campaign state with Chapter 1 Level 1 unlocked.
  factory CampaignProgress.initial() {
    return const CampaignProgress(
      levels: {
        'c1_l01': LevelProgress(
          levelId: 'c1_l01',
          isUnlocked: true,
          isCompleted: false,
          bestStars: 0,
        ),
      },
      highestUnlockedLevelId: 'c1_l01',
    );
  }
}
