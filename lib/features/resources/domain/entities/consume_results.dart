/// Outcome of an attempt to consume a Hint assist.
enum HintConsumeResult {
  /// Consumed one of the level's 2 free hints.
  consumedFree,

  /// Consumed an extra hint earned from a Rewarded Ad.
  consumedRewarded,

  /// No free hints or rewarded credits remain; player must watch an ad.
  requiresAd;

  bool get isConsumed =>
      this == consumedFree || this == consumedRewarded;
}

/// Outcome of an attempt to consume a 3-second Replay peek.
enum ReplayConsumeResult {
  /// Consumed the level's single free replay.
  consumedFree,

  /// Consumed an extra replay peek earned from a Rewarded Ad.
  consumedRewarded,

  /// Free replay is used and no rewarded credits remain; player must watch an ad.
  requiresAd;

  bool get isConsumed =>
      this == consumedFree || this == consumedRewarded;
}
