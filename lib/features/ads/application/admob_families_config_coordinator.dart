import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../age_gate/data/repositories/age_gate_repository.dart';
import 'ump_consent_service.dart';

/// Resolution status of Mind Grid's neutral age verification screening.
enum AgeVerificationStatus {
  /// Resolving persisted age verification from local storage.
  loading,

  /// A valid v2 age category (`'child'`, `'teen'`, or `'older'`) is verified.
  verified,

  /// No valid age category exists (first install or corrupt data purged).
  requiresSelection,

  /// Storage read/write failed; gameplay and ads stay blocked until retry succeeds.
  storageError,
}

/// Structured outcome of applying Google Play Families AdMob [RequestConfiguration].
@immutable
class AdMobConfigResult {
  const AdMobConfigResult({
    required this.success,
    required this.appliedTreatment,
    required this.ageCategory,
    this.errorMessage,
  });

  /// True only if [MobileAds.instance.updateRequestConfiguration] completed
  /// without exception or timeout and was not superseded by a newer update.
  final bool success;

  /// The [AgeRestrictedTreatment] resolved for [ageCategory].
  final AgeRestrictedTreatment appliedTreatment;

  /// The normalized verified age category (`'child'`, `'teen'`, `'older'`, or `null`).
  final String? ageCategory;

  /// Diagnostic details if [success] is false.
  final String? errorMessage;
}

/// Fail-closed, serialized coordinator for Google Play Families AdMob
/// configuration, UMP/GDPR adult consent gating, and SDK initialization
/// lifecycle (`google_mobile_ads: 9.2.0`).
///
/// Strict initialization sequence:
/// 1. Read and verify stored age (`'child'`, `'teen'`, or `'older'`).
/// 2. If age is missing, invalid, or corrupt: perform ZERO UMP or MobileAds calls.
/// 3. Apply [RequestConfiguration] (`MaxAdContentRating.g` + resolved [AgeRestrictedTreatment]).
/// 4. If age is `'older'` (18+): resolve Google UMP consent via [gatherAdultConsentIfNeeded]
///    and verify `canRequestAds == true` before initializing MobileAds or loading ads.
///    Selecting `'older'` in Age Gate is NOT equivalent to granting ad consent.
/// 5. If age is `'child'` or `'teen'`: keep child-directed treatment (`AgeRestrictedTreatment.child`
///    + `nonPersonalizedAds: true`) and never bypass via adult consent.
/// 6. Initialize [MobileAds.instance.initialize] once (single-flight, 12s timeout).
/// 7. Only then permit [RewardedAd.load] and ad display.
class AdMobFamiliesConfigCoordinator {
  AdMobFamiliesConfigCoordinator({
    Future<void> Function(RequestConfiguration config)? configUpdater,
    Future<void> Function()? sdkInitializer,
    bool Function()? platformCheck,
    UmpConsentService? umpConsentService,
    this.sdkInitTimeout = defaultSdkInitTimeout,
  })  : _configUpdater = configUpdater ?? _defaultConfigUpdater,
        _sdkInitializer = sdkInitializer ?? _defaultSdkInitializer,
        _platformCheck = platformCheck ?? _defaultPlatformCheck,
        _umpConsentService = umpConsentService ?? UmpConsentService.instance;

  /// Default timeout for awaiting native `MobileAds.instance.initialize()`.
  static const Duration defaultSdkInitTimeout = Duration(seconds: 12);

  /// Process-wide singleton coordinator used by startup, Age Gate, and ad services.
  static final AdMobFamiliesConfigCoordinator instance =
      AdMobFamiliesConfigCoordinator();

  static bool _defaultPlatformCheck() =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> _defaultConfigUpdater(RequestConfiguration config) async {
    await MobileAds.instance
        .updateRequestConfiguration(config)
        .timeout(const Duration(seconds: 3));
  }

  static Future<void> _defaultSdkInitializer() async {
    await MobileAds.instance.initialize();
  }

  final Future<void> Function(RequestConfiguration config) _configUpdater;
  final Future<void> Function() _sdkInitializer;
  final bool Function() _platformCheck;
  final UmpConsentService _umpConsentService;
  final Duration sdkInitTimeout;

  bool _isConfigured = false;
  bool _isMobileAdsInitialized = false;
  String? _targetAgeCategory;
  AgeRestrictedTreatment _appliedTreatment = AgeRestrictedTreatment.child;
  int _configGeneration = 0;
  Future<AdMobConfigResult>? _inFlightUpdate;

  // UMP / GDPR consent state (strictly applicable to verified 'older' users).
  bool _isAdultConsentResolved = false;
  bool _canRequestAdsByConsent = false;
  bool _isPrivacyOptionsRequired = false;
  ConsentStatus _adultConsentStatus = ConsentStatus.unknown;

  // Single-flight wrapper around native MobileAds.initialize() to prevent duplicate init.
  Future<bool>? _nativeInitOutcome;
  int? _nativeInitGeneration;

  /// Whether a valid v2 age category (`'child'`, `'teen'`, or `'older'`) is verified.
  bool get hasVerifiedAgeCategory =>
      AgeGateRepository.isValidCategory(_targetAgeCategory);

  /// Whether the active verified user is in the 18+ (`'older'`) bracket.
  bool get isAdultUser =>
      _targetAgeCategory == AgeGateRepository.categoryOlder;

  /// Whether the latest target age category has been confirmed applied to AdMob.
  bool get isConfigured => _isConfigured;

  /// Whether UMP consent has been evaluated for the current adult session.
  bool get isAdultConsentResolved => _isAdultConsentResolved;

  /// Latest UMP [ConsentStatus] for adult sessions.
  ConsentStatus get adultConsentStatus => _adultConsentStatus;

  /// Whether UMP requires a Privacy Options entry point (e.g., EEA/UK/CH adults).
  bool get isPrivacyOptionsRequired => isAdultUser && _isPrivacyOptionsRequired;

  /// Whether consent requirements are satisfied for the active age category.
  /// - `'child'` / `'teen'`: governed by child-directed treatment (no adult UMP bypass).
  /// - `'older'`: requires UMP resolution AND `canRequestAds == true`.
  /// - unknown / unverified: `false` (fail-closed).
  bool get isConsentPermittingAds {
    if (!hasVerifiedAgeCategory) return false;
    if (!isAdultUser) return true;
    return _isAdultConsentResolved && _canRequestAdsByConsent;
  }

  /// Whether [MobileAds.instance.initialize] has completed after configuration.
  bool get isMobileAdsInitialized => _isMobileAdsInitialized;

  /// Whether a single-flight native SDK initialization is currently in flight.
  bool get isInitializingMobileAds => _nativeInitOutcome != null;

  /// Whether age is verified, Families configuration succeeded, applicable UMP
  /// consent permits ads, and SDK initialization completed.
  bool get isReadyForAds =>
      hasVerifiedAgeCategory &&
      _isConfigured &&
      isConsentPermittingAds &&
      _isMobileAdsInitialized;

  /// Monotonically increasing generation counter invalidating stale cached ads.
  int get configGeneration => _configGeneration;

  /// Latest verified age category (`'child'`, `'teen'`, `'older'`, or `null`).
  String? get targetAgeCategory => _targetAgeCategory;

  /// Last successfully resolved [AgeRestrictedTreatment].
  AgeRestrictedTreatment get appliedTreatment => _appliedTreatment;

  /// Maps stored age categories to [AgeRestrictedTreatment]:
  /// - `'child'` (<16)   -> [AgeRestrictedTreatment.child]
  /// - `'teen'` (16–17)  -> [AgeRestrictedTreatment.child]
  /// - `'older'` (18+)   -> [AgeRestrictedTreatment.unspecified]
  /// - `null` / unknown  -> [AgeRestrictedTreatment.child] (fail-closed)
  static AgeRestrictedTreatment resolveTreatment(String? ageCategory) {
    switch (ageCategory) {
      case AgeGateRepository.categoryOlder:
        return AgeRestrictedTreatment.unspecified;
      case AgeGateRepository.categoryTeen:
      case AgeGateRepository.categoryChild:
      default:
        return AgeRestrictedTreatment.child;
    }
  }

  /// Builds an [AdRequest] matching the active verified age category and consent state.
  ///
  /// - `'older'` (18+) with [AgeRestrictedTreatment.unspecified] AND verified UMP consent:
  ///   returns `const AdRequest()` (UMP SDK supplies the stored TC/consent signals).
  /// - `'child'`, `'teen'`, unconsented adult, or unknown/unverified:
  ///   returns `const AdRequest(nonPersonalizedAds: true)`.
  AdRequest buildAdRequest() {
    if (_targetAgeCategory == AgeGateRepository.categoryOlder &&
        _appliedTreatment == AgeRestrictedTreatment.unspecified &&
        _isAdultConsentResolved &&
        _canRequestAdsByConsent) {
      return const AdRequest();
    }
    return const AdRequest(nonPersonalizedAds: true);
  }

  /// Applies [RequestConfiguration] serialized against any in-flight update.
  ///
  /// Resets adult UMP consent state whenever the target age category changes so
  /// stale consent from another user bracket can never leak across sessions.
  Future<AdMobConfigResult> applyConfiguration({String? ageCategory}) {
    final int generation = ++_configGeneration;
    final String? verifiedCategory =
        AgeGateRepository.isValidCategory(ageCategory) ? ageCategory : null;
    final bool categoryChanged = _targetAgeCategory != verifiedCategory;
    _targetAgeCategory = verifiedCategory;
    _isConfigured = false;

    if (categoryChanged || verifiedCategory != AgeGateRepository.categoryOlder) {
      _resetAdultConsentState();
    }

    final AgeRestrictedTreatment treatment = resolveTreatment(verifiedCategory);
    final Future<AdMobConfigResult>? previous = _inFlightUpdate;

    final Future<AdMobConfigResult> current = () async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {}
      }

      if (generation != _configGeneration) {
        return AdMobConfigResult(
          success: false,
          appliedTreatment: treatment,
          ageCategory: verifiedCategory,
          errorMessage: 'Superseded by a newer age configuration update',
        );
      }

      if (verifiedCategory == null) {
        _appliedTreatment = AgeRestrictedTreatment.child;
        _isConfigured = false;
        _resetAdultConsentState();
        return const AdMobConfigResult(
          success: false,
          appliedTreatment: AgeRestrictedTreatment.child,
          ageCategory: null,
          errorMessage: 'Age category is unknown or unverified',
        );
      }

      if (!_platformCheck()) {
        return AdMobConfigResult(
          success: false,
          appliedTreatment: treatment,
          ageCategory: verifiedCategory,
          errorMessage: 'Platform not supported for mobile ads',
        );
      }

      try {
        await _configUpdater(
          RequestConfiguration(
            maxAdContentRating: MaxAdContentRating.g,
            ageRestrictedTreatment: treatment,
          ),
        );

        if (generation != _configGeneration) {
          return AdMobConfigResult(
            success: false,
            appliedTreatment: treatment,
            ageCategory: verifiedCategory,
            errorMessage: 'Superseded during configuration apply',
          );
        }

        _appliedTreatment = treatment;
        _isConfigured = true;
        return AdMobConfigResult(
          success: true,
          appliedTreatment: treatment,
          ageCategory: verifiedCategory,
        );
      } catch (e) {
        debugPrint('[AdMob] RequestConfiguration update error: $e');
        if (generation == _configGeneration) {
          _isConfigured = false;
        }
        return AdMobConfigResult(
          success: false,
          appliedTreatment: treatment,
          ageCategory: verifiedCategory,
          errorMessage: e.toString(),
        );
      }
    }();

    _inFlightUpdate = current;
    current.whenComplete(() {
      if (identical(_inFlightUpdate, current)) {
        _inFlightUpdate = null;
      }
    });
    return current;
  }

  /// Resolves Google UMP / GDPR consent when the verified user is `'older'` (18+).
  ///
  /// - For `'child'` / `'teen'`: does NOT run adult UMP flow (returns immediately;
  ///   child-directed treatment stays strictly active).
  /// - For unknown/unverified age: fail-closed (`canRequestAds: false`, zero UMP calls).
  /// - For `'older'`: invokes UMP `requestConsentInfoUpdate` + `loadAndShowConsentFormIfRequired`
  ///   and updates `_canRequestAdsByConsent` / `_isPrivacyOptionsRequired`.
  /// - Never throws: network or UMP failures safely disable ads without blocking gameplay.
  Future<UmpConsentResult> gatherAdultConsentIfNeeded() async {
    if (_inFlightUpdate != null) {
      await _inFlightUpdate;
    }

    if (!hasVerifiedAgeCategory) {
      return UmpConsentResult.unavailable;
    }

    // Never run adult UMP consent for child or teen users.
    if (!isAdultUser) {
      return const UmpConsentResult(
        canRequestAds: true,
        consentStatus: ConsentStatus.notRequired,
        isPrivacyOptionsRequired: false,
      );
    }

    if (!_platformCheck()) {
      _resetAdultConsentState();
      return UmpConsentResult.unavailable;
    }

    final int generationAtStart = _configGeneration;
    final UmpConsentResult result =
        await _umpConsentService.gatherAdultConsent();

    if (generationAtStart != _configGeneration || !isAdultUser) {
      return UmpConsentResult.unavailable;
    }

    _isAdultConsentResolved = true;
    _canRequestAdsByConsent = result.canRequestAds;
    _adultConsentStatus = result.consentStatus;
    _isPrivacyOptionsRequired = result.isPrivacyOptionsRequired;
    return result;
  }

  /// Presents UMP Privacy Options form for verified adult users (e.g., EEA/UK/CH)
  /// and increments [configGeneration] so stale cached ads are invalidated.
  Future<UmpConsentResult> showAdultPrivacyOptions() async {
    if (!isAdultUser || !_platformCheck()) {
      return UmpConsentResult.unavailable;
    }

    final int generationAtStart = _configGeneration;
    final UmpConsentResult result =
        await _umpConsentService.showPrivacyOptionsForm();

    if (generationAtStart != _configGeneration || !isAdultUser) {
      return UmpConsentResult.unavailable;
    }

    _configGeneration++;
    _isAdultConsentResolved = true;
    _canRequestAdsByConsent = result.canRequestAds;
    _adultConsentStatus = result.consentStatus;
    _isPrivacyOptionsRequired = result.isPrivacyOptionsRequired;
    return result;
  }

  Future<bool> _startOrReuseNativeInit(int verifiedGeneration) {
    if (_nativeInitOutcome != null) {
      _nativeInitGeneration = verifiedGeneration;
      return _nativeInitOutcome!;
    }

    _nativeInitGeneration = verifiedGeneration;
    late final Future<bool> outcome;
    outcome = () async {
      try {
        await _sdkInitializer();
        if (!identical(_nativeInitOutcome, outcome)) {
          return false;
        }
        if (_nativeInitGeneration == _configGeneration &&
            hasVerifiedAgeCategory &&
            _isConfigured &&
            isConsentPermittingAds) {
          _isMobileAdsInitialized = true;
          return true;
        }
        return false;
      } catch (e) {
        debugPrint('[AdMob] MobileAds initialization error: $e');
        return false;
      } finally {
        if (identical(_nativeInitOutcome, outcome)) {
          _nativeInitOutcome = null;
          _nativeInitGeneration = null;
        }
      }
    }();

    _nativeInitOutcome = outcome;
    return outcome;
  }

  /// Initializes Google Mobile Ads SDK once, strictly AFTER an age category is
  /// verified, [RequestConfiguration] has succeeded, AND (for `'older'` users)
  /// UMP consent reports `canRequestAds == true`.
  Future<bool> initializeMobileAds() async {
    if (_inFlightUpdate != null) {
      await _inFlightUpdate;
    }

    if (!hasVerifiedAgeCategory) {
      debugPrint(
        '[AdMob] Skipping MobileAds.initialize(): Age category not verified.',
      );
      return false;
    }

    if (!_isConfigured) {
      debugPrint(
        '[AdMob] Skipping MobileAds.initialize(): RequestConfiguration not applied.',
      );
      return false;
    }

    if (!isConsentPermittingAds) {
      debugPrint(
        '[AdMob] Skipping MobileAds.initialize(): Required adult UMP consent not granted.',
      );
      return false;
    }

    if (_isMobileAdsInitialized) return true;
    if (!_platformCheck()) return false;

    final int generationAtStart = _configGeneration;
    final Future<bool> outcome = _startOrReuseNativeInit(generationAtStart);

    try {
      final bool completed = await outcome.timeout(sdkInitTimeout);
      if (!completed) return false;
      return generationAtStart == _configGeneration && isReadyForAds;
    } on TimeoutException catch (e) {
      debugPrint(
        '[AdMob] MobileAds initialization timed out after '
        '${sdkInitTimeout.inSeconds}s: $e',
      );
      return false;
    }
  }

  /// Ensures age verification, Families configuration, UMP consent (if adult),
  /// and SDK initialization are all complete before allowing any ad request.
  Future<bool> ensureReadyForAdRequest() async {
    if (!_platformCheck()) return false;

    if (_inFlightUpdate != null) {
      await _inFlightUpdate;
    }

    if (!hasVerifiedAgeCategory) {
      debugPrint('[AdMob] Blocking ad request: Age category not verified.');
      return false;
    }

    if (!_isConfigured) {
      final AdMobConfigResult retryResult =
          await applyConfiguration(ageCategory: _targetAgeCategory);
      if (!retryResult.success) {
        return false;
      }
    }

    if (isAdultUser && !_isAdultConsentResolved) {
      final consent = await gatherAdultConsentIfNeeded();
      if (!consent.canRequestAds) {
        debugPrint(
          '[AdMob] Blocking ad request: Adult UMP consent unavailable or denied.',
        );
        return false;
      }
    }

    if (!isConsentPermittingAds) {
      return false;
    }

    if (!_isMobileAdsInitialized) {
      final bool initialized = await initializeMobileAds();
      if (!initialized) {
        return false;
      }
    }

    return isReadyForAds;
  }

  /// Invalidates in-memory verified state if persistent verification is missing
  /// or erased, preventing an unverified session from serving ads.
  void invalidateUnverifiedState() {
    _configGeneration++;
    _targetAgeCategory = null;
    _isConfigured = false;
    _appliedTreatment = AgeRestrictedTreatment.child;
    _resetAdultConsentState();
  }

  void _resetAdultConsentState() {
    _isAdultConsentResolved = false;
    _canRequestAdsByConsent = false;
    _isPrivacyOptionsRequired = false;
    _adultConsentStatus = ConsentStatus.unknown;
  }

  /// Resets coordinator state for isolated unit tests.
  @visibleForTesting
  void resetForTesting() {
    _isConfigured = false;
    _isMobileAdsInitialized = false;
    _targetAgeCategory = null;
    _appliedTreatment = AgeRestrictedTreatment.child;
    _configGeneration = 0;
    _inFlightUpdate = null;
    _nativeInitOutcome = null;
    _nativeInitGeneration = null;
    _resetAdultConsentState();
  }
}
