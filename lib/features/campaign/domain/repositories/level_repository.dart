import '../entities/campaign_foundation.dart';
import '../entities/chapter_info.dart';
import '../entities/puzzle_level.dart';

/// Contract for accessing campaign levels and chapter metadata.
abstract class LevelRepository {
  /// Returns all 100 campaign levels in canonical progression order.
  List<PuzzleLevel> getAllLevels();

  /// Retrieves a specific level by its canonical ID (e.g., 'c1_l01'),
  /// or returns null if no level matches the identifier.
  PuzzleLevel? getLevelById(String id);

  /// Retrieves all 20 levels belonging to [chapterId] in sequential order.
  List<PuzzleLevel> getLevelsByChapter(CampaignChapterId chapterId);

  /// Retrieves chapter metadata for [chapterId], or null if invalid.
  ChapterInfo? getChapterInfo(CampaignChapterId chapterId);

  /// Retrieves metadata for all five campaign chapters in order.
  List<ChapterInfo> getAllChapters();

  /// Resolves the next sequential campaign level following [currentLevelId].
  /// Returns null if [currentLevelId] is the terminal campaign level ('c5_l20')
  /// or does not exist.
  PuzzleLevel? getNextLevel(String currentLevelId);
}
