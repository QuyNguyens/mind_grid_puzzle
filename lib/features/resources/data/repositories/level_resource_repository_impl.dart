import 'dart:convert';

import '../../domain/entities/consume_results.dart';
import '../../domain/entities/level_resource_state.dart';
import '../../domain/repositories/level_resource_repository.dart';
import '../datasources/level_resource_local_datasource.dart';

/// Implementation of LevelResourceRepository backed by SharedPreferences.
/// Provides independent tracking of hints, replays, and shield revivals per level.
class LevelResourceRepositoryImpl implements LevelResourceRepository {
  LevelResourceRepositoryImpl({required this._dataSource});

  final LevelResourceLocalDataSource _dataSource;

  @override
  Future<LevelResourceState> getResourceState(String levelId) async {
    final rawJson = await _dataSource.getRawLevelResource(levelId);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final map = jsonDecode(rawJson) as Map<String, dynamic>;
        return LevelResourceState.fromJson(map);
      } catch (_) {
        // Fallback on parse failure
      }
    }
    return LevelResourceState(levelId: levelId);
  }

  Future<void> _saveState(LevelResourceState state) async {
    await _dataSource.saveRawLevelResource(
      state.levelId,
      jsonEncode(state.toJson()),
    );
  }

  @override
  Future<HintConsumeResult> consumeHint(String levelId) async {
    final state = await getResourceState(levelId);

    // 1. Check free hints (2 free per level)
    if (state.freeHintsUsed < LevelResourceState.maxFreeHintsPerLevel) {
      final updated = state.copyWith(freeHintsUsed: state.freeHintsUsed + 1);
      await _saveState(updated);
      return HintConsumeResult.consumedFree;
    }

    // 2. Check rewarded hint credits
    if (state.rewardedHintCredits > 0) {
      final updated = state.copyWith(
        rewardedHintCredits: state.rewardedHintCredits - 1,
      );
      await _saveState(updated);
      return HintConsumeResult.consumedRewarded;
    }

    // 3. No hint quota remains
    return HintConsumeResult.requiresAd;
  }

  @override
  Future<LevelResourceState> addRewardedHintCredit(
    String levelId, {
    int amount = 1,
  }) async {
    final state = await getResourceState(levelId);
    final updated = state.copyWith(
      rewardedHintCredits: state.rewardedHintCredits + amount,
    );
    await _saveState(updated);
    return updated;
  }

  @override
  Future<ReplayConsumeResult> consumeReplay(String levelId) async {
    final state = await getResourceState(levelId);

    // 1. Check free replay peek (1 free per level)
    if (!state.freeReplayUsed) {
      final updated = state.copyWith(freeReplayUsed: true);
      await _saveState(updated);
      return ReplayConsumeResult.consumedFree;
    }

    // 2. Check rewarded replay credits
    if (state.rewardedReplayCredits > 0) {
      final updated = state.copyWith(
        rewardedReplayCredits: state.rewardedReplayCredits - 1,
      );
      await _saveState(updated);
      return ReplayConsumeResult.consumedRewarded;
    }

    // 3. No replay quota remains
    return ReplayConsumeResult.requiresAd;
  }

  @override
  Future<LevelResourceState> addRewardedReplayCredit(
    String levelId, {
    int amount = 1,
  }) async {
    final state = await getResourceState(levelId);
    final updated = state.copyWith(
      rewardedReplayCredits: state.rewardedReplayCredits + amount,
    );
    await _saveState(updated);
    return updated;
  }

  @override
  Future<LevelResourceState> recordShieldRevival(String levelId) async {
    final state = await getResourceState(levelId);
    final updated = state.copyWith(
      shieldRevivalCount: state.shieldRevivalCount + 1,
    );
    await _saveState(updated);
    return updated;
  }
}
