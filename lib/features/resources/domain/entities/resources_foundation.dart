/// Foundational domain definitions for Mind Grid Gameplay Resource Economy.
///
/// Design constraints:
/// - Daily Plays: 3 free play attempts per day (replenished daily at 00:00 Asia/Ho_Chi_Minh).
/// - Free Hints: 2 free hints per level (tracked independently per level).
/// - Free Replay: 1 free 3-second peek per level (tracked independently per level).
/// - Shields: 3 shields per level; on 3rd mistake, player can watch Rewarded Ad to restore 3 shields before terminal defeat.
/// - Additional resources can be granted via AdMob Rewarded Ads with atomic idempotency.
library;

export 'consume_results.dart';
export 'daily_play_state.dart';
export 'level_resource_state.dart';
