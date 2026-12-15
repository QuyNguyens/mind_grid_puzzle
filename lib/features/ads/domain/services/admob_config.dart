import 'package:flutter/foundation.dart';

/// Centralized, fail-closed AdMob configuration for Mind Grid.
///
/// Guarantees:
/// - Debug / local development builds default to Google official sample
///   Rewarded Ad Unit IDs so testing never serves live production ads.
/// - Production (`--dart-define=ADMOB_ENV_PRODUCTION=true`) and release builds
///   (`kReleaseMode`) strictly reject Google sample IDs, empty/placeholder IDs,
///   and malformed IDs.
/// - Production IDs are supplied at build time via `--dart-define`:
///   - `ADMOB_ENV_PRODUCTION=true`
///   - `ADMOB_ANDROID_APP_ID=ca-app-pub-...~...`
///   - `ADMOB_ANDROID_REWARDED_AD_UNIT_ID=ca-app-pub-.../...` (or `ADMOB_REWARDED_AD_UNIT_ID`)
///   - `ADMOB_IOS_REWARDED_AD_UNIT_ID=ca-app-pub-.../...`
class AdMobConfig {
  const AdMobConfig._();

  /// Prefix shared by all Google official sample/test AdMob identifiers.
  static const String googleSamplePublisherPrefix =
      'ca-app-pub-3940256099942544';

  /// Official Google-provided sample Android App ID (debug/testing only).
  static const String testAndroidAppId =
      'ca-app-pub-3940256099942544~3347511713';

  /// Official Google-provided sample Android Rewarded Ad Unit ID (debug/testing only).
  static const String testRewardedAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';

  /// Official Google-provided sample iOS Rewarded Ad Unit ID (debug/testing only).
  static const String testIosRewardedAdUnitId =
      'ca-app-pub-3940256099942544/1712485313';

  /// Placeholder marker indicating a production ID has not yet been supplied.
  static const String unconfiguredPlaceholder = 'YOUR_PROD_ADMOB_ID';

  /// Compile-time flag enabling production AdMob mode.
  static const bool isProductionEnvironment = bool.fromEnvironment(
    'ADMOB_ENV_PRODUCTION',
  );

  static const String _envAndroidAppId = String.fromEnvironment(
    'ADMOB_ANDROID_APP_ID',
  );

  static const String _envAndroidRewardedAdUnitId = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_AD_UNIT_ID',
  );

  static const String _envGenericRewardedAdUnitId = String.fromEnvironment(
    'ADMOB_REWARDED_AD_UNIT_ID',
  );

  static const String _envIosRewardedAdUnitId = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_AD_UNIT_ID',
  );

  static final RegExp _adMobAppIdPattern = RegExp(r'^ca-app-pub-\d+~\d+$');
  static final RegExp _adMobAdUnitIdPattern = RegExp(r'^ca-app-pub-\d+/\d+$');

  /// Returns `true` if [id] belongs to Google's sample/test publisher prefix.
  static bool isGoogleSampleId(String? id) {
    if (id == null) return false;
    return id.trim().startsWith(googleSamplePublisherPrefix);
  }

  /// Returns `true` if [id] is missing, blank, or an unconfigured placeholder.
  static bool isUnconfiguredPlaceholder(String? id) {
    if (id == null) return true;
    final String trimmed = id.trim();
    return trimmed.isEmpty ||
        trimmed == unconfiguredPlaceholder ||
        trimmed.startsWith('YOUR_');
  }

  /// Returns `true` if [id] matches the AdMob App ID format (`ca-app-pub-<pub>~<app>`).
  static bool isValidAdMobAppId(String? id) {
    if (id == null) return false;
    return _adMobAppIdPattern.hasMatch(id.trim());
  }

  /// Returns `true` if [id] matches the AdMob Ad Unit ID format (`ca-app-pub-<pub>/<unit>`).
  static bool isValidAdMobAdUnitId(String? id) {
    if (id == null) return false;
    return _adMobAdUnitIdPattern.hasMatch(id.trim());
  }

  /// True when a release build was compiled without `ADMOB_ENV_PRODUCTION=true`.
  static bool get isReleaseMisconfigured =>
      kReleaseMode && !isProductionEnvironment;

  /// Resolves the Android App ID with explicit overrides for deterministic testing.
  static String resolveAndroidAppId({
    required bool isReleaseMode,
    required bool isProductionEnv,
    String? envAppIdOverride,
  }) {
    final String envCandidate = (envAppIdOverride ?? _envAndroidAppId).trim();

    if (isProductionEnv) {
      if (isUnconfiguredPlaceholder(envCandidate)) {
        throw StateError(
          'Mind Grid Production Android AdMob App ID is missing. '
          'Supply --dart-define=ADMOB_ANDROID_APP_ID=ca-app-pub-...~...',
        );
      }
      if (isGoogleSampleId(envCandidate)) {
        throw StateError(
          'Refusing to use Google sample AdMob App ID ($envCandidate) in production mode.',
        );
      }
      if (!isValidAdMobAppId(envCandidate)) {
        throw StateError(
          'Invalid Mind Grid Production AdMob App ID format ($envCandidate).',
        );
      }
      return envCandidate;
    }

    if (isReleaseMode) {
      throw StateError(
        'Release build attempted without --dart-define=ADMOB_ENV_PRODUCTION=true. '
        'Refusing to ship without explicit production AdMob configuration.',
      );
    }

    if (!isUnconfiguredPlaceholder(envCandidate) &&
        isValidAdMobAppId(envCandidate)) {
      return envCandidate;
    }
    return testAndroidAppId;
  }

  /// Resolves the Android Rewarded Ad Unit ID with explicit overrides for testing.
  static String resolveRewardedAdUnitId({
    required bool isReleaseMode,
    required bool isProductionEnv,
    String? envUnitIdOverride,
  }) {
    final String rawEnv = envUnitIdOverride ??
        (_envAndroidRewardedAdUnitId.isNotEmpty
            ? _envAndroidRewardedAdUnitId
            : _envGenericRewardedAdUnitId);
    final String envCandidate = rawEnv.trim();

    if (isProductionEnv) {
      if (isUnconfiguredPlaceholder(envCandidate)) {
        throw StateError(
          'Mind Grid Production Rewarded Ad Unit ID is missing. '
          'Supply --dart-define=ADMOB_ANDROID_REWARDED_AD_UNIT_ID=ca-app-pub-.../...',
        );
      }
      if (isGoogleSampleId(envCandidate)) {
        throw StateError(
          'Refusing to use Google sample Rewarded Ad Unit ID ($envCandidate) in production mode.',
        );
      }
      if (!isValidAdMobAdUnitId(envCandidate)) {
        throw StateError(
          'Invalid Mind Grid Production Rewarded Ad Unit ID format ($envCandidate).',
        );
      }
      return envCandidate;
    }

    if (isReleaseMode) {
      throw StateError(
        'Release build attempted without --dart-define=ADMOB_ENV_PRODUCTION=true. '
        'Refusing to ship Google sample Rewarded Ad Unit ID in a release build.',
      );
    }

    if (!isUnconfiguredPlaceholder(envCandidate) &&
        isValidAdMobAdUnitId(envCandidate)) {
      return envCandidate;
    }
    return testRewardedAdUnitId;
  }

  /// Resolves the iOS Rewarded Ad Unit ID with explicit overrides for testing.
  static String resolveIosRewardedAdUnitId({
    required bool isReleaseMode,
    required bool isProductionEnv,
    String? envUnitIdOverride,
  }) {
    final String rawEnv = envUnitIdOverride ??
        (_envIosRewardedAdUnitId.isNotEmpty
            ? _envIosRewardedAdUnitId
            : _envGenericRewardedAdUnitId);
    final String envCandidate = rawEnv.trim();

    if (isProductionEnv) {
      if (isUnconfiguredPlaceholder(envCandidate)) {
        throw StateError(
          'Mind Grid Production iOS Rewarded Ad Unit ID is missing. '
          'Supply --dart-define=ADMOB_IOS_REWARDED_AD_UNIT_ID=ca-app-pub-.../...',
        );
      }
      if (isGoogleSampleId(envCandidate)) {
        throw StateError(
          'Refusing to use Google sample iOS Rewarded Ad Unit ID ($envCandidate) in production mode.',
        );
      }
      if (!isValidAdMobAdUnitId(envCandidate)) {
        throw StateError(
          'Invalid Mind Grid Production iOS Rewarded Ad Unit ID format ($envCandidate).',
        );
      }
      return envCandidate;
    }

    if (isReleaseMode) {
      throw StateError(
        'Release build attempted without --dart-define=ADMOB_ENV_PRODUCTION=true. '
        'Refusing to ship Google sample iOS Rewarded Ad Unit ID in a release build.',
      );
    }

    if (!isUnconfiguredPlaceholder(envCandidate) &&
        isValidAdMobAdUnitId(envCandidate)) {
      return envCandidate;
    }
    return testIosRewardedAdUnitId;
  }

  static String get androidAppId => resolveAndroidAppId(
        isReleaseMode: kReleaseMode,
        isProductionEnv: isProductionEnvironment,
      );

  static String get rewardedAdUnitId => resolveRewardedAdUnitId(
        isReleaseMode: kReleaseMode,
        isProductionEnv: isProductionEnvironment,
      );

  static String get iosRewardedAdUnitId => resolveIosRewardedAdUnitId(
        isReleaseMode: kReleaseMode,
        isProductionEnv: isProductionEnvironment,
      );

  /// Validates that both the platform App ID (on Android) and Rewarded Ad Unit ID
  /// are valid non-sample production IDs when running in production or release mode.
  /// Returns the validated Rewarded Ad Unit ID; throws [StateError] on any misconfiguration.
  static String validateAndResolveRewardedUnitId({
    required bool isAndroid,
    required bool isReleaseMode,
    required bool isProductionEnv,
    String? envAppIdOverride,
    String? envUnitIdOverride,
  }) {
    if (isAndroid && (isReleaseMode || isProductionEnv)) {
      resolveAndroidAppId(
        isReleaseMode: isReleaseMode,
        isProductionEnv: isProductionEnv,
        envAppIdOverride: envAppIdOverride,
      );
    }
    return isAndroid
        ? resolveRewardedAdUnitId(
            isReleaseMode: isReleaseMode,
            isProductionEnv: isProductionEnv,
            envUnitIdOverride: envUnitIdOverride,
          )
        : resolveIosRewardedAdUnitId(
            isReleaseMode: isReleaseMode,
            isProductionEnv: isProductionEnv,
            envUnitIdOverride: envUnitIdOverride,
          );
  }
}
