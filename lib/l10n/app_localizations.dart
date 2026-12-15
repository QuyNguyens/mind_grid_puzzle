import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Mind Grid'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Color Memory Puzzle'**
  String get appTagline;

  /// No description provided for @appDescription.
  ///
  /// In en, this message translates to:
  /// **'Challenge your visual memory by memorizing and reconstructing vibrant color patterns.'**
  String get appDescription;

  /// No description provided for @buttonPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get buttonPlay;

  /// No description provided for @buttonCampaign.
  ///
  /// In en, this message translates to:
  /// **'Campaign'**
  String get buttonCampaign;

  /// No description provided for @buttonEndless.
  ///
  /// In en, this message translates to:
  /// **'Endless'**
  String get buttonEndless;

  /// No description provided for @buttonSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get buttonSettings;

  /// No description provided for @buttonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get buttonContinue;

  /// No description provided for @buttonRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get buttonRestart;

  /// No description provided for @buttonReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get buttonReplay;

  /// No description provided for @buttonNextLevel.
  ///
  /// In en, this message translates to:
  /// **'Next Level'**
  String get buttonNextLevel;

  /// No description provided for @buttonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get buttonRetry;

  /// No description provided for @buttonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get buttonClose;

  /// No description provided for @buttonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get buttonCancel;

  /// No description provided for @buttonConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get buttonConfirm;

  /// No description provided for @buttonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get buttonBack;

  /// No description provided for @livesCount.
  ///
  /// In en, this message translates to:
  /// **'Lives: {count}/3'**
  String livesCount(int count);

  /// No description provided for @hintsCount.
  ///
  /// In en, this message translates to:
  /// **'Hints: {count}/2'**
  String hintsCount(int count);

  /// No description provided for @mistakesCount.
  ///
  /// In en, this message translates to:
  /// **'Mistakes: {current}/3'**
  String mistakesCount(int current);

  /// No description provided for @elapsedTime.
  ///
  /// In en, this message translates to:
  /// **'Time: {time}'**
  String elapsedTime(String time);

  /// No description provided for @chapterTitle.
  ///
  /// In en, this message translates to:
  /// **'Chapter {chapter}'**
  String chapterTitle(int chapter);

  /// No description provided for @levelTitle.
  ///
  /// In en, this message translates to:
  /// **'Level {level}'**
  String levelTitle(int level);

  /// No description provided for @phaseMemorize.
  ///
  /// In en, this message translates to:
  /// **'Memorize the pattern!'**
  String get phaseMemorize;

  /// No description provided for @phaseReconstruct.
  ///
  /// In en, this message translates to:
  /// **'Reconstruct the pattern'**
  String get phaseReconstruct;

  /// No description provided for @memorizeCountdown.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s remaining'**
  String memorizeCountdown(int seconds);

  /// No description provided for @actionPeekPattern.
  ///
  /// In en, this message translates to:
  /// **'Peek Pattern (3s)'**
  String get actionPeekPattern;

  /// No description provided for @cellLocked.
  ///
  /// In en, this message translates to:
  /// **'Cell Locked'**
  String get cellLocked;

  /// No description provided for @cellIncorrect.
  ///
  /// In en, this message translates to:
  /// **'Wrong color! Mistake recorded.'**
  String get cellIncorrect;

  /// No description provided for @victoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Level Complete!'**
  String get victoryTitle;

  /// No description provided for @gameOverTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of Mistakes!'**
  String get gameOverTitle;

  /// No description provided for @gameOverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You reached the 3-mistake limit for this session.'**
  String get gameOverSubtitle;

  /// No description provided for @reviveWithAd.
  ///
  /// In en, this message translates to:
  /// **'Revive (+2 Mistakes)'**
  String get reviveWithAd;

  /// No description provided for @adLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading ad...'**
  String get adLoading;

  /// No description provided for @adNotReady.
  ///
  /// In en, this message translates to:
  /// **'Ad is not ready yet. Please try again.'**
  String get adNotReady;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageVietnamese.
  ///
  /// In en, this message translates to:
  /// **'Tiếng Việt'**
  String get languageVietnamese;

  /// No description provided for @soundSfx.
  ///
  /// In en, this message translates to:
  /// **'Sound Effects'**
  String get soundSfx;

  /// No description provided for @soundBgm.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get soundBgm;

  /// No description provided for @soundHaptics.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get soundHaptics;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get privacyPolicy;

  /// No description provided for @howToPlay.
  ///
  /// In en, this message translates to:
  /// **'How to Play'**
  String get howToPlay;

  /// No description provided for @soundEnabled.
  ///
  /// In en, this message translates to:
  /// **'Sound: On'**
  String get soundEnabled;

  /// No description provided for @soundDisabled.
  ///
  /// In en, this message translates to:
  /// **'Sound: Off'**
  String get soundDisabled;

  /// No description provided for @hintAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Free Hints Exhausted'**
  String get hintAdTitle;

  /// No description provided for @hintAdMessage.
  ///
  /// In en, this message translates to:
  /// **'You have used all 2 free hints for this level. Watch a short rewarded video to get 1 additional hint?'**
  String get hintAdMessage;

  /// No description provided for @replayAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Free Replay Used'**
  String get replayAdTitle;

  /// No description provided for @replayAdMessage.
  ///
  /// In en, this message translates to:
  /// **'You have used the free replay peek for this level. Watch a short rewarded video to peek at the pattern again for 3 seconds?'**
  String get replayAdMessage;

  /// No description provided for @shieldRevivalTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of Shields!'**
  String get shieldRevivalTitle;

  /// No description provided for @shieldRevivalMessage.
  ///
  /// In en, this message translates to:
  /// **'You ran out of shields! Watch a rewarded video to restore 3 shields and continue this level?'**
  String get shieldRevivalMessage;

  /// No description provided for @dailyPlayAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Out of Daily Plays'**
  String get dailyPlayAdTitle;

  /// No description provided for @dailyPlayAdMessage.
  ///
  /// In en, this message translates to:
  /// **'You have used all daily play attempts. Watch a short rewarded video to get 1 more play attempt now?'**
  String get dailyPlayAdMessage;

  /// No description provided for @restartConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Restart'**
  String get restartConfirmTitle;

  /// No description provided for @restartConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to restart? Current progress will be lost and 1 daily play attempt will be consumed.'**
  String get restartConfirmMessage;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
