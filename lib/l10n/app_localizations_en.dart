// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mind Grid';

  @override
  String get appTagline => 'Color Memory Puzzle';

  @override
  String get appDescription =>
      'Challenge your visual memory by memorizing and reconstructing vibrant color patterns.';

  @override
  String get buttonPlay => 'Play';

  @override
  String get buttonCampaign => 'Campaign';

  @override
  String get buttonEndless => 'Endless';

  @override
  String get buttonSettings => 'Settings';

  @override
  String get buttonContinue => 'Continue';

  @override
  String get buttonRestart => 'Restart';

  @override
  String get buttonReplay => 'Replay';

  @override
  String get buttonNextLevel => 'Next Level';

  @override
  String get buttonRetry => 'Retry';

  @override
  String get buttonClose => 'Close';

  @override
  String get buttonCancel => 'Cancel';

  @override
  String get buttonConfirm => 'Confirm';

  @override
  String get buttonBack => 'Back';

  @override
  String livesCount(int count) {
    return 'Lives: $count/3';
  }

  @override
  String hintsCount(int count) {
    return 'Hints: $count/2';
  }

  @override
  String mistakesCount(int current) {
    return 'Mistakes: $current/3';
  }

  @override
  String elapsedTime(String time) {
    return 'Time: $time';
  }

  @override
  String chapterTitle(int chapter) {
    return 'Chapter $chapter';
  }

  @override
  String levelTitle(int level) {
    return 'Level $level';
  }

  @override
  String get phaseMemorize => 'Memorize the pattern!';

  @override
  String get phaseReconstruct => 'Reconstruct the pattern';

  @override
  String memorizeCountdown(int seconds) {
    return '${seconds}s remaining';
  }

  @override
  String get actionPeekPattern => 'Peek Pattern (3s)';

  @override
  String get cellLocked => 'Cell Locked';

  @override
  String get cellIncorrect => 'Wrong color! Mistake recorded.';

  @override
  String get victoryTitle => 'Level Complete!';

  @override
  String get gameOverTitle => 'Out of Mistakes!';

  @override
  String get gameOverSubtitle =>
      'You reached the 3-mistake limit for this session.';

  @override
  String get reviveWithAd => 'Revive (+2 Mistakes)';

  @override
  String get adLoading => 'Loading ad...';

  @override
  String get adNotReady => 'Ad is not ready yet. Please try again.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get soundSfx => 'Sound Effects';

  @override
  String get soundBgm => 'Music';

  @override
  String get soundHaptics => 'Haptic Feedback';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get howToPlay => 'How to Play';

  @override
  String get soundEnabled => 'Sound: On';

  @override
  String get soundDisabled => 'Sound: Off';

  @override
  String get hintAdTitle => 'Free Hints Exhausted';

  @override
  String get hintAdMessage =>
      'You have used all 2 free hints for this level. Watch a short rewarded video to get 1 additional hint?';

  @override
  String get replayAdTitle => 'Free Replay Used';

  @override
  String get replayAdMessage =>
      'You have used the free replay peek for this level. Watch a short rewarded video to peek at the pattern again for 3 seconds?';

  @override
  String get shieldRevivalTitle => 'Out of Shields!';

  @override
  String get shieldRevivalMessage =>
      'You ran out of shields! Watch a rewarded video to restore 3 shields and continue this level?';

  @override
  String get dailyPlayAdTitle => 'Out of Daily Plays';

  @override
  String get dailyPlayAdMessage =>
      'You have used all daily play attempts. Watch a short rewarded video to get 1 more play attempt now?';

  @override
  String get restartConfirmTitle => 'Confirm Restart';

  @override
  String get restartConfirmMessage =>
      'Are you sure you want to restart? Current progress will be lost and 1 daily play attempt will be consumed.';
}
