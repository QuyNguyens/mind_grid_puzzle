import '../entities/consume_results.dart';
import '../entities/level_resource_state.dart';

/// Clean Architecture domain repository managing per-level resources.
abstract class LevelResourceRepository {
  /// Retrieves or initializes resource state for [levelId].
  Future<LevelResourceState> getResourceState(String levelId);

  /// Attempts to consume 1 Hint assist for [levelId].
  /// First draws from 2 free hints, then from rewarded credits, or returns [HintConsumeResult.requiresAd].
  Future<HintConsumeResult> consumeHint(String levelId);

  /// Grants [amount] additional Hint credits for [levelId] upon verified ad completion.
  Future<LevelResourceState> addRewardedHintCredit(
    String levelId, {
    int amount = 1,
  });

  /// Attempts to consume 1 3-second Replay peek for [levelId].
  /// First draws from 1 free replay, then from rewarded credits, or returns [ReplayConsumeResult.requiresAd].
  Future<ReplayConsumeResult> consumeReplay(String levelId);

  /// Grants [amount] additional Replay credits for [levelId] upon verified ad completion.
  Future<LevelResourceState> addRewardedReplayCredit(
    String levelId, {
    int amount = 1,
  });

  /// Records a successful Shield Revival via Rewarded Ad for [levelId].
  Future<LevelResourceState> recordShieldRevival(String levelId);
}
