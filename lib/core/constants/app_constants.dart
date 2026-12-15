/// Centralized application constants and design bounds for Mind Grid.
class AppConstants {
  const AppConstants._();

  static const String appName = 'Mind Grid';
  static const String appVersion = '1.0.0';
  static const String buildNumber = '1';

  // Game rules & parameters (Preserved for future phases)
  static const int campaignChaptersCount = 5;
  static const int levelsPerChapter = 20;
  static const int totalCampaignLevels = campaignChaptersCount * levelsPerChapter; // 100 levels

  static const int minGridDimension = 2; // 2x2
  static const int maxGridDimension = 6; // 6x6

  static const int maxDailyLives = 3;
  static const int maxDailyHints = 2;
  static const int maxMistakeAllowance = 3; // 3rd mistake causes failure

  static const int replayPatternDurationSeconds = 3; // 3-second Replay Ad peek

  // Storage Keys for SharedPreferences
  static const String keyUserLocale = 'mindgrid_user_selected_locale_v1';
  static const String keySfxEnabled = 'mindgrid_sound_sfx_enabled_v1';
  static const String keyBgmEnabled = 'mindgrid_sound_bgm_enabled_v1';
  static const String keyHapticsEnabled = 'mindgrid_haptics_enabled_v1';
  static const String keyCampaignProgress = 'mindgrid_campaign_progress_v1';
  static const String keyActiveGameSession = 'mindgrid_active_session_v1';
  static const String keyDailyPlayState = 'mindgrid_daily_play_state_v1';
  static const String keyLevelResourcesPrefix = 'mindgrid_level_resources_v1_';
  static const String keyDeductedAttemptSessionIds = 'mindgrid_deducted_attempt_session_ids_v1';
}
