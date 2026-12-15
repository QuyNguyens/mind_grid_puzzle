import '../../domain/entities/level_progress.dart';

/// DTO for serializing level progress with schema versioning.
class LevelProgressDto {
  const LevelProgressDto({
    required this.levelId,
    required this.isUnlocked,
    required this.isCompleted,
    required this.bestStars,
    this.bestTimeSeconds,
  });

  final String levelId;
  final bool isUnlocked;
  final bool isCompleted;
  final int bestStars;
  final int? bestTimeSeconds;

  factory LevelProgressDto.fromEntity(LevelProgress entity) {
    return LevelProgressDto(
      levelId: entity.levelId,
      isUnlocked: entity.isUnlocked,
      isCompleted: entity.isCompleted,
      bestStars: entity.bestStars,
      bestTimeSeconds: entity.bestTimeSeconds,
    );
  }

  LevelProgress toEntity() {
    return LevelProgress(
      levelId: levelId,
      isUnlocked: isUnlocked,
      isCompleted: isCompleted,
      bestStars: bestStars.clamp(0, 3),
      bestTimeSeconds: bestTimeSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
        'level_id': levelId,
        'is_unlocked': isUnlocked,
        'is_completed': isCompleted,
        'best_stars': bestStars,
        if (bestTimeSeconds != null) 'best_time_seconds': bestTimeSeconds,
      };

  factory LevelProgressDto.fromJson(Map<String, dynamic> json) {
    final id = json['level_id'] as String? ?? '';
    final isUnlocked = json['is_unlocked'] as bool? ?? (id == 'c1_l01');
    final isCompleted = json['is_completed'] as bool? ?? false;
    final bestStars = (json['best_stars'] as int? ?? 0).clamp(0, 3);
    final bestTimeSeconds = json['best_time_seconds'] as int?;

    return LevelProgressDto(
      levelId: id,
      isUnlocked: isUnlocked,
      isCompleted: isCompleted,
      bestStars: bestStars,
      bestTimeSeconds: bestTimeSeconds,
    );
  }
}
