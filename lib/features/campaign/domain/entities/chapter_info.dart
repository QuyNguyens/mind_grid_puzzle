import 'package:flutter/foundation.dart';
import 'campaign_foundation.dart';

/// Immutable domain entity representing metadata for a campaign chapter.
@immutable
class ChapterInfo {
  const ChapterInfo({
    required this.chapterId,
    required this.title,
    required this.description,
    required this.chapterNumber,
    required this.firstLevelId,
    required this.lastLevelId,
    this.totalLevels = 20,
  });

  /// The chapter identifier enum.
  final CampaignChapterId chapterId;

  /// Chapter display title.
  final String title;

  /// Chapter theme and gameplay description.
  final String description;

  /// Sequential chapter number (1..5).
  final int chapterNumber;

  /// Identifier of the first level in this chapter (e.g., 'c1_l01').
  final String firstLevelId;

  /// Identifier of the final level in this chapter (e.g., 'c1_l20').
  final String lastLevelId;

  /// Total number of levels contained in this chapter (strictly 20).
  final int totalLevels;

  /// Metadata for all five official campaign chapters.
  static const List<ChapterInfo> allChapters = [
    ChapterInfo(
      chapterId: CampaignChapterId.chapter1,
      chapterNumber: 1,
      title: 'Dawn of Focus',
      description: 'Foundational 2×2 & 3×3 grids. Master primary colors and basic recall.',
      firstLevelId: 'c1_l01',
      lastLevelId: 'c1_l20',
      totalLevels: 20,
    ),
    ChapterInfo(
      chapterId: CampaignChapterId.chapter2,
      chapterNumber: 2,
      title: 'Expanding Horizons',
      description: '3×3 and 4×4 patterns. Introduces additional colors and intricate spatial arrangements.',
      firstLevelId: 'c2_l01',
      lastLevelId: 'c2_l20',
      totalLevels: 20,
    ),
    ChapterInfo(
      chapterId: CampaignChapterId.chapter3,
      chapterNumber: 3,
      title: 'Chromatic Harmony',
      description: 'Dense 4×4 grids with 4 to 5 distinct colors. Requires disciplined pattern scanning.',
      firstLevelId: 'c3_l01',
      lastLevelId: 'c3_l20',
      totalLevels: 20,
    ),
    ChapterInfo(
      chapterId: CampaignChapterId.chapter4,
      chapterNumber: 4,
      title: 'Prismatic Labyrinth',
      description: 'Challenging 4×4 and 5×5 grids with 5 to 6 colors and compressed memorization intervals.',
      firstLevelId: 'c4_l01',
      lastLevelId: 'c4_l20',
      totalLevels: 20,
    ),
    ChapterInfo(
      chapterId: CampaignChapterId.chapter5,
      chapterNumber: 5,
      title: 'Master Architect',
      description: 'Apex 5×5 and 6×6 grids spanning up to 7 colors. Peak memory mastery.',
      firstLevelId: 'c5_l01',
      lastLevelId: 'c5_l20',
      totalLevels: 20,
    ),
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChapterInfo &&
          runtimeType == other.runtimeType &&
          chapterId == other.chapterId;

  @override
  int get hashCode => chapterId.hashCode;

  @override
  String toString() =>
      'ChapterInfo(chapter: $chapterNumber, title: "$title", levels: $firstLevelId..$lastLevelId)';
}
