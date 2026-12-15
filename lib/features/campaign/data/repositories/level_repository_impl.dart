import '../../domain/entities/campaign_foundation.dart';
import '../../domain/entities/chapter_info.dart';
import '../../domain/entities/puzzle_level.dart';
import '../../domain/repositories/level_repository.dart';
import '../../domain/services/special_level_difficulty_generator.dart';
import '../levels/chapter_1_levels.dart';
import '../levels/chapter_2_levels.dart';
import '../levels/chapter_3_levels.dart';
import '../levels/chapter_4_levels.dart';
import '../levels/chapter_5_levels.dart';

/// In-memory, deterministic implementation of [LevelRepository].
/// Aggregates all 100 handcrafted campaign levels across 5 chapters.
class LevelRepositoryImpl implements LevelRepository {
  LevelRepositoryImpl() {
    _init();
  }

  static late final List<PuzzleLevel> _allLevels;
  static late final Map<String, PuzzleLevel> _levelsById;
  static late final Map<CampaignChapterId, List<PuzzleLevel>> _levelsByChapter;
  static late final Map<String, PuzzleLevel> _nextLevelMap;
  static late final Map<CampaignChapterId, ChapterInfo> _chaptersById;
  static bool _initialized = false;

  static void _init() {
    if (_initialized) return;

    final calibratedChapter1 = List<PuzzleLevel>.unmodifiable(
      chapter1Levels.map(SpecialLevelDifficultyGenerator.applyDifficultyIfSpecial),
    );
    final calibratedChapter2 = List<PuzzleLevel>.unmodifiable(
      chapter2Levels.map(SpecialLevelDifficultyGenerator.applyDifficultyIfSpecial),
    );
    final calibratedChapter3 = List<PuzzleLevel>.unmodifiable(
      chapter3Levels.map(SpecialLevelDifficultyGenerator.applyDifficultyIfSpecial),
    );
    final calibratedChapter4 = List<PuzzleLevel>.unmodifiable(
      chapter4Levels.map(SpecialLevelDifficultyGenerator.applyDifficultyIfSpecial),
    );
    final calibratedChapter5 = List<PuzzleLevel>.unmodifiable(
      chapter5Levels.map(SpecialLevelDifficultyGenerator.applyDifficultyIfSpecial),
    );

    final combined = <PuzzleLevel>[
      ...calibratedChapter1,
      ...calibratedChapter2,
      ...calibratedChapter3,
      ...calibratedChapter4,
      ...calibratedChapter5,
    ];

    _allLevels = List.unmodifiable(combined);

    final byId = <String, PuzzleLevel>{};
    final byChapter = <CampaignChapterId, List<PuzzleLevel>>{
      CampaignChapterId.chapter1: calibratedChapter1,
      CampaignChapterId.chapter2: calibratedChapter2,
      CampaignChapterId.chapter3: calibratedChapter3,
      CampaignChapterId.chapter4: calibratedChapter4,
      CampaignChapterId.chapter5: calibratedChapter5,
    };

    final nextMap = <String, PuzzleLevel>{};

    for (int i = 0; i < combined.length; i++) {
      final current = combined[i];
      byId[current.id] = current;

      if (i + 1 < combined.length) {
        nextMap[current.id] = combined[i + 1];
      }
    }

    _levelsById = Map.unmodifiable(byId);
    _levelsByChapter = Map.unmodifiable(byChapter);
    _nextLevelMap = Map.unmodifiable(nextMap);

    final chaptersMap = <CampaignChapterId, ChapterInfo>{};
    for (final ch in ChapterInfo.allChapters) {
      chaptersMap[ch.chapterId] = ch;
    }
    _chaptersById = Map.unmodifiable(chaptersMap);

    _initialized = true;
  }

  @override
  List<PuzzleLevel> getAllLevels() => _allLevels;

  @override
  PuzzleLevel? getLevelById(String id) => _levelsById[id];

  @override
  List<PuzzleLevel> getLevelsByChapter(CampaignChapterId chapterId) =>
      _levelsByChapter[chapterId] ?? const <PuzzleLevel>[];

  @override
  ChapterInfo? getChapterInfo(CampaignChapterId chapterId) =>
      _chaptersById[chapterId];

  @override
  List<ChapterInfo> getAllChapters() => ChapterInfo.allChapters;

  @override
  PuzzleLevel? getNextLevel(String currentLevelId) => _nextLevelMap[currentLevelId];
}
