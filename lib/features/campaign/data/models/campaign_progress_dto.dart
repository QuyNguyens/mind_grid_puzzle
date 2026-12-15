import '../../domain/entities/campaign_progress.dart';
import '../../domain/entities/level_progress.dart';
import 'level_progress_dto.dart';

/// DTO for serializing overall campaign progress with schema versioning.
class CampaignProgressDto {
  const CampaignProgressDto({
    this.version = currentVersion,
    required this.highestUnlockedLevelId,
    required this.levels,
  });

  static const int currentVersion = 1;

  final int version;
  final String highestUnlockedLevelId;
  final Map<String, LevelProgressDto> levels;

  factory CampaignProgressDto.fromEntity(CampaignProgress entity) {
    final levelsDto = entity.levels.map(
      (k, v) => MapEntry(k, LevelProgressDto.fromEntity(v)),
    );

    return CampaignProgressDto(
      version: currentVersion,
      highestUnlockedLevelId: entity.highestUnlockedLevelId,
      levels: levelsDto,
    );
  }

  CampaignProgress toEntity() {
    final progressMap = levels.map((k, v) => MapEntry(k, v.toEntity()));

    // Guarantee Level 1 is always unlocked
    if (!progressMap.containsKey('c1_l01')) {
      progressMap['c1_l01'] = const LevelProgress(
        levelId: 'c1_l01',
        isUnlocked: true,
        isCompleted: false,
        bestStars: 0,
      );
    } else {
      progressMap['c1_l01'] = progressMap['c1_l01']!.copyWith(isUnlocked: true);
    }

    final highestId = highestUnlockedLevelId.isNotEmpty
        ? highestUnlockedLevelId
        : 'c1_l01';

    return CampaignProgress(
      levels: progressMap,
      highestUnlockedLevelId: highestId,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'highest_unlocked_level_id': highestUnlockedLevelId,
        'levels': levels.map((k, v) => MapEntry(k, v.toJson())),
      };

  factory CampaignProgressDto.fromJson(Map<String, dynamic> json) {
    final version = json['version'] as int? ?? 1;
    final highestUnlocked =
        json['highest_unlocked_level_id'] as String? ?? 'c1_l01';

    final rawLevels = json['levels'];
    final levels = <String, LevelProgressDto>{};

    if (rawLevels is Map<String, dynamic>) {
      for (final entry in rawLevels.entries) {
        if (entry.value is Map<String, dynamic>) {
          levels[entry.key] =
              LevelProgressDto.fromJson(entry.value as Map<String, dynamic>);
        }
      }
    }

    return CampaignProgressDto(
      version: version,
      highestUnlockedLevelId: highestUnlocked,
      levels: levels,
    );
  }
}
