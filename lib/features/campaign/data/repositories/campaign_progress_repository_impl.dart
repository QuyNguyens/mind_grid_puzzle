import 'dart:convert';
import 'dart:math';
import '../../domain/entities/campaign_progress.dart';
import '../../domain/entities/level_progress.dart';
import '../../domain/repositories/campaign_progress_repository.dart';
import '../datasources/campaign_progress_local_datasource.dart';
import '../models/campaign_progress_dto.dart';

/// Implementation of CampaignProgressRepository guaranteeing idempotency and progress invariants.
class CampaignProgressRepositoryImpl implements CampaignProgressRepository {
  CampaignProgressRepositoryImpl({
    required CampaignProgressLocalDataSource localDataSource,
  }) : _dataSource = localDataSource;

  final CampaignProgressLocalDataSource _dataSource;
  CampaignProgress? _cachedProgress;

  @override
  Future<CampaignProgress> getProgress() async {
    if (_cachedProgress != null) return _cachedProgress!;

    try {
      final raw = await _dataSource.getRawProgress();
      if (raw == null || raw.isEmpty) {
        final initial = CampaignProgress.initial();
        await _save(initial);
        _cachedProgress = initial;
        return initial;
      }

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final dto = CampaignProgressDto.fromJson(json);
      final entity = dto.toEntity();
      _cachedProgress = entity;
      return entity;
    } catch (_) {
      // Graceful fallback on corrupt data
      final initial = CampaignProgress.initial();
      _cachedProgress = initial;
      return initial;
    }
  }

  @override
  Future<CampaignProgress> recordLevelCompletion({
    required String levelId,
    required int earnedStars,
    required int elapsedSeconds,
  }) async {
    final current = await getProgress();
    final existing = current.getLevelProgress(levelId);

    // Invariant: Best stars must never decrease
    final newBestStars = max(existing.bestStars, earnedStars.clamp(1, 3));

    // Invariant: Best time preserves the minimum elapsed seconds
    final newBestTime = existing.bestTimeSeconds == null
        ? elapsedSeconds
        : min(existing.bestTimeSeconds!, elapsedSeconds);

    final updatedLevel = existing.copyWith(
      isUnlocked: true,
      isCompleted: true,
      bestStars: newBestStars,
      bestTimeSeconds: newBestTime,
    );

    final updatedLevels = Map<String, LevelProgress>.from(current.levels);
    updatedLevels[levelId] = updatedLevel;

    // Invariant: Automatically unlock next sequential level
    var highestUnlocked = current.highestUnlockedLevelId;
    final nextId = CampaignProgress.getNextLevelId(levelId);
    if (nextId != null) {
      final existingNext = current.getLevelProgress(nextId);
      updatedLevels[nextId] = existingNext.copyWith(isUnlocked: true);
      highestUnlocked = nextId;
    }

    final updatedCampaign = CampaignProgress(
      levels: updatedLevels,
      highestUnlockedLevelId: highestUnlocked,
    );

    // Persist to storage FIRST; only update in-memory cache upon confirmed success
    await _save(updatedCampaign);
    _cachedProgress = updatedCampaign;
    return updatedCampaign;
  }

  @override
  Future<CampaignProgress> unlockLevel(String levelId) async {
    final current = await getProgress();
    final existing = current.getLevelProgress(levelId);
    if (existing.isUnlocked) return current;

    final updatedLevels = Map<String, LevelProgress>.from(current.levels);
    updatedLevels[levelId] = existing.copyWith(isUnlocked: true);

    final updatedCampaign = CampaignProgress(
      levels: updatedLevels,
      highestUnlockedLevelId: levelId,
    );

    await _save(updatedCampaign);
    _cachedProgress = updatedCampaign;
    return updatedCampaign;
  }

  @override
  Future<void> resetProgress() async {
    final success = await _dataSource.clearRawProgress();
    if (!success) {
      throw StateError('Failed to clear campaign progress from local storage.');
    }
    _cachedProgress = CampaignProgress.initial();
  }

  Future<void> _save(CampaignProgress progress) async {
    final dto = CampaignProgressDto.fromEntity(progress);
    final raw = jsonEncode(dto.toJson());
    final success = await _dataSource.saveRawProgress(raw);
    if (!success) {
      throw StateError('Failed to persist campaign progress to local storage.');
    }
  }
}
