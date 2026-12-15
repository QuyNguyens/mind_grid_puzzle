/// Immutable state tracking per-level Hint, Replay, and Shield Revival resources.
/// Independent from campaign star ratings and level completion records.
class LevelResourceState {
  const LevelResourceState({
    required this.levelId,
    this.freeHintsUsed = 0,
    this.rewardedHintCredits = 0,
    this.freeReplayUsed = false,
    this.rewardedReplayCredits = 0,
    this.shieldRevivalCount = 0,
  });

  /// Maximum free hints allotted per level.
  static const int maxFreeHintsPerLevel = 2;

  /// Identifier of the campaign level (e.g., 'c1_l01').
  final String levelId;

  /// Count of free hints consumed for this level (0..2).
  final int freeHintsUsed;

  /// Count of extra hints earned via Rewarded Ads for this level.
  final int rewardedHintCredits;

  /// Whether the single free 3-second Replay peek has been consumed.
  final bool freeReplayUsed;

  /// Count of extra replays earned via Rewarded Ads for this level.
  final int rewardedReplayCredits;

  /// Count of times shields were revived via Rewarded Ads in this level.
  final int shieldRevivalCount;

  /// Remaining free hints (0..2).
  int get freeHintsRemaining =>
      (maxFreeHintsPerLevel - freeHintsUsed).clamp(0, maxFreeHintsPerLevel);

  /// Total available hints (free + rewarded credits).
  int get totalHintsAvailable => freeHintsRemaining + rewardedHintCredits;

  /// Whether a free hint can be consumed immediately.
  bool get hasFreeHint => freeHintsRemaining > 0;

  /// Whether a rewarded hint credit is available.
  bool get hasRewardedHint => rewardedHintCredits > 0;

  /// Whether any hint (free or rewarded) is available without watching an ad.
  bool get hasAnyHint => totalHintsAvailable > 0;

  /// Whether the free replay is still available.
  bool get freeReplayAvailable => !freeReplayUsed;

  /// Total available replays (free + rewarded credits).
  int get totalReplaysAvailable =>
      (freeReplayAvailable ? 1 : 0) + rewardedReplayCredits;

  /// Whether any replay peek is available without watching an ad.
  bool get hasAnyReplay => totalReplaysAvailable > 0;

  LevelResourceState copyWith({
    String? levelId,
    int? freeHintsUsed,
    int? rewardedHintCredits,
    bool? freeReplayUsed,
    int? rewardedReplayCredits,
    int? shieldRevivalCount,
  }) {
    return LevelResourceState(
      levelId: levelId ?? this.levelId,
      freeHintsUsed: freeHintsUsed ?? this.freeHintsUsed,
      rewardedHintCredits: rewardedHintCredits ?? this.rewardedHintCredits,
      freeReplayUsed: freeReplayUsed ?? this.freeReplayUsed,
      rewardedReplayCredits:
          rewardedReplayCredits ?? this.rewardedReplayCredits,
      shieldRevivalCount: shieldRevivalCount ?? this.shieldRevivalCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'levelId': levelId,
        'freeHintsUsed': freeHintsUsed,
        'rewardedHintCredits': rewardedHintCredits,
        'freeReplayUsed': freeReplayUsed,
        'rewardedReplayCredits': rewardedReplayCredits,
        'shieldRevivalCount': shieldRevivalCount,
      };

  factory LevelResourceState.fromJson(Map<String, dynamic> json) {
    return LevelResourceState(
      levelId: json['levelId'] as String? ?? '',
      freeHintsUsed: json['freeHintsUsed'] as int? ?? 0,
      rewardedHintCredits: json['rewardedHintCredits'] as int? ?? 0,
      freeReplayUsed: json['freeReplayUsed'] as bool? ?? false,
      rewardedReplayCredits: json['rewardedReplayCredits'] as int? ?? 0,
      shieldRevivalCount: json['shieldRevivalCount'] as int? ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LevelResourceState &&
        other.levelId == levelId &&
        other.freeHintsUsed == freeHintsUsed &&
        other.rewardedHintCredits == rewardedHintCredits &&
        other.freeReplayUsed == freeReplayUsed &&
        other.rewardedReplayCredits == rewardedReplayCredits &&
        other.shieldRevivalCount == shieldRevivalCount;
  }

  @override
  int get hashCode => Object.hash(
        levelId,
        freeHintsUsed,
        rewardedHintCredits,
        freeReplayUsed,
        rewardedReplayCredits,
        shieldRevivalCount,
      );
}
