/// Immutable representation of player's daily play attempts economy.
/// Configured for 'Asia/Ho_Chi_Minh' (UTC+7) calendar reset.
class DailyPlayState {
  const DailyPlayState({
    required this.localDate,
    this.freeAttemptsRemaining = defaultDailyFreeAttempts,
    this.rewardedAttemptsRemaining = 0,
  });

  /// Default quota of 3 free play attempts per local calendar day.
  static const int defaultDailyFreeAttempts = 3;

  /// ISO date string in YYYY-MM-DD format for Asia/Ho_Chi_Minh.
  final String localDate;

  /// Number of free daily attempts remaining for today (0..3).
  final int freeAttemptsRemaining;

  /// Number of extra attempts earned via Rewarded Ads.
  final int rewardedAttemptsRemaining;

  /// Total playable attempts available to the player.
  int get totalAttemptsRemaining =>
      freeAttemptsRemaining + rewardedAttemptsRemaining;

  /// Whether the player can start a level or confirm a restart.
  bool get canPlay => totalAttemptsRemaining > 0;

  DailyPlayState copyWith({
    String? localDate,
    int? freeAttemptsRemaining,
    int? rewardedAttemptsRemaining,
  }) {
    return DailyPlayState(
      localDate: localDate ?? this.localDate,
      freeAttemptsRemaining:
          freeAttemptsRemaining ?? this.freeAttemptsRemaining,
      rewardedAttemptsRemaining:
          rewardedAttemptsRemaining ?? this.rewardedAttemptsRemaining,
    );
  }

  Map<String, dynamic> toJson() => {
        'localDate': localDate,
        'freeAttemptsRemaining': freeAttemptsRemaining,
        'rewardedAttemptsRemaining': rewardedAttemptsRemaining,
      };

  factory DailyPlayState.fromJson(Map<String, dynamic> json) {
    return DailyPlayState(
      localDate: json['localDate'] as String? ?? '',
      freeAttemptsRemaining: json['freeAttemptsRemaining'] as int? ??
          defaultDailyFreeAttempts,
      rewardedAttemptsRemaining:
          json['rewardedAttemptsRemaining'] as int? ?? 0,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DailyPlayState &&
        other.localDate == localDate &&
        other.freeAttemptsRemaining == freeAttemptsRemaining &&
        other.rewardedAttemptsRemaining == rewardedAttemptsRemaining;
  }

  @override
  int get hashCode => Object.hash(
        localDate,
        freeAttemptsRemaining,
        rewardedAttemptsRemaining,
      );
}
