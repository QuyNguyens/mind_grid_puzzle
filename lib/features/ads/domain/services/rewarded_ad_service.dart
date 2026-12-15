import 'dart:async';

/// Supported rewarded ad reward types for MindGrid.
enum RewardType {
  /// Grants an additional hint when level free hints are depleted.
  extraHint,

  /// Re-reveals the target pattern for 3 seconds during a level.
  memoryReplay,

  /// Restores 3 shields when all mistakes are exhausted in a level.
  extraShield,

  /// Grants an additional daily play attempt when daily allowance is exhausted.
  extraDailyPlay,
}

/// Lifecycle states of a Rewarded Ad.
enum RewardedAdState {
  initial,
  loading,
  loaded,
  showing,
  failed,
}

/// Clean Architecture interface for Rewarded Video Ads.
abstract class RewardedAdService {
  /// Preloads an ad only if Families configuration & SDK initialization are ready.
  Future<void> initialize();

  /// Preloads a rewarded ad unit after verifying Families configuration readiness.
  Future<void> loadRewardedAd();

  /// Disposes any cached ad and invalidates in-flight loads when configuration
  /// is unverified, failed, or invalidated.
  void clearUnconfiguredAd();

  /// Disposes any stale cached ad and reloads under the latest active configuration.
  void reloadAd();

  /// Indicates whether a rewarded video ad is loaded and ready for presentation.
  bool get isAdLoaded;

  /// Current lifecycle state of the rewarded ad.
  RewardedAdState get state;

  /// Broadcast stream notifying listeners of ad state transitions.
  Stream<RewardedAdState> get stateStream;

  /// Presents the rewarded ad to the user.
  ///
  /// - [rewardType]: The game mechanic requesting the ad.
  /// - [onUserEarnedReward]: Invoked strictly once upon confirmed reward verification.
  /// - [onAdFailedToShow]: Invoked when display fails (e.g. network failure, unconfigured age).
  /// - [onAdDismissed]: Invoked when the ad is closed by the user.
  /// Returns `true` if display succeeded, `false` otherwise.
  Future<bool> showRewardedAd({
    required RewardType rewardType,
    required void Function(RewardType type, int amount) onUserEarnedReward,
    void Function(String error)? onAdFailedToShow,
    void Function()? onAdDismissed,
  });

  /// Releases ad resources when no longer needed.
  void dispose();
}
