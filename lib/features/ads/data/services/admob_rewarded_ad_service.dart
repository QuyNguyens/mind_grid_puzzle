import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../application/admob_families_config_coordinator.dart';
import '../../domain/services/admob_config.dart';
import '../../domain/services/rewarded_ad_service.dart';

/// Injectable loader signature for [RewardedAd.load] enabling deterministic tests.
typedef RewardedAdLoader = Future<void> Function({
  required String adUnitId,
  required AdRequest request,
  required RewardedAdLoadCallback rewardedAdLoadCallback,
});

/// Fail-closed Google Mobile Ads Rewarded Ad implementation for Mind Grid.
///
/// Families compliance guarantees:
/// - Never calls `MobileAds.instance.initialize()` directly.
/// - Every `RewardedAd.load` passes through
///   [AdMobFamiliesConfigCoordinator.ensureReadyForAdRequest] and uses
///   [AdMobFamiliesConfigCoordinator.buildAdRequest].
/// - Blocks ad loading and presentation when age is unverified or configuration fails.
/// - Tracks `configGeneration` to dispose and reject stale cached ads whenever
///   age configuration changes.
/// - Enforces bounded exponential backoff retries and at-most-once reward dispatch.
class AdMobRewardedAdService implements RewardedAdService {
  AdMobRewardedAdService({
    AdMobFamiliesConfigCoordinator? configCoordinator,
    RewardedAdLoader? adLoader,
    String Function()? adUnitIdResolver,
    bool Function()? platformCheck,
    Duration Function(int retryAttempt)? retryDelayBuilder,
    bool? enableDesktopSimulation,
    this.maxRetries = 3,
  })  : _configCoordinator =
            configCoordinator ?? AdMobFamiliesConfigCoordinator.instance,
        _adLoader = adLoader ?? _defaultAdLoader,
        _adUnitIdResolver = adUnitIdResolver ?? _defaultAdUnitIdResolver,
        _platformCheck = platformCheck ?? _defaultPlatformCheck,
        _retryDelayBuilder = retryDelayBuilder ?? _defaultRetryDelayBuilder,
        _enableDesktopSimulation = enableDesktopSimulation ??
            const bool.fromEnvironment(
              'ADMOB_ENABLE_DESKTOP_SIMULATION',
              defaultValue: false,
            );

  final AdMobFamiliesConfigCoordinator _configCoordinator;
  final RewardedAdLoader _adLoader;
  final String Function() _adUnitIdResolver;
  final bool Function() _platformCheck;
  final Duration Function(int retryAttempt) _retryDelayBuilder;
  final bool _enableDesktopSimulation;
  final int maxRetries;

  RewardedAd? _rewardedAd;
  int? _loadedAdConfigGeneration;
  RewardedAdState _state = RewardedAdState.initial;
  final StreamController<RewardedAdState> _stateController =
      StreamController<RewardedAdState>.broadcast();

  Timer? _retryTimer;
  int _retryCount = 0;
  int _loadToken = 0;
  bool _isLoading = false;
  bool _isDisposed = false;

  static bool _defaultPlatformCheck() =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static String _defaultAdUnitIdResolver() {
    final isAndroid = !kIsWeb && !Platform.isIOS;
    return AdMobConfig.validateAndResolveRewardedUnitId(
      isAndroid: isAndroid,
      isReleaseMode: kReleaseMode,
      isProductionEnv: AdMobConfig.isProductionEnvironment,
    );
  }

  static Duration _defaultRetryDelayBuilder(int retryAttempt) =>
      Duration(seconds: 1 << retryAttempt);

  static Future<void> _defaultAdLoader({
    required String adUnitId,
    required AdRequest request,
    required RewardedAdLoadCallback rewardedAdLoadCallback,
  }) async {
    await RewardedAd.load(
      adUnitId: adUnitId,
      request: request,
      rewardedAdLoadCallback: rewardedAdLoadCallback,
    );
  }

  bool get _isMobile => _platformCheck();

  @override
  RewardedAdState get state => _state;

  @override
  Stream<RewardedAdState> get stateStream => _stateController.stream;

  @override
  bool get isAdLoaded {
    if (_isDisposed || _state != RewardedAdState.loaded) return false;
    if (!_isMobile) {
      return _enableDesktopSimulation &&
          _configCoordinator.hasVerifiedAgeCategory;
    }
    return _rewardedAd != null &&
        _configCoordinator.isReadyForAds &&
        _loadedAdConfigGeneration == _configCoordinator.configGeneration;
  }

  void _updateState(RewardedAdState newState) {
    _state = newState;
    if (!_stateController.isClosed) {
      _stateController.add(newState);
    }
  }

  @override
  Future<void> initialize() async {
    if (_isDisposed) return;
    if (_isMobile) {
      if (_configCoordinator.isReadyForAds) {
        await loadRewardedAd();
      }
      return;
    }

    if (_enableDesktopSimulation && _configCoordinator.hasVerifiedAgeCategory) {
      await loadRewardedAd();
    }
  }

  @override
  Future<void> loadRewardedAd() async {
    if (_isDisposed) return;
    if (_isLoading ||
        _state == RewardedAdState.loaded ||
        _state == RewardedAdState.showing) {
      return;
    }

    if (!_isMobile) {
      if (!_enableDesktopSimulation ||
          !_configCoordinator.hasVerifiedAgeCategory) {
        _updateState(RewardedAdState.failed);
        return;
      }
      final int loadToken = ++_loadToken;
      _isLoading = true;
      _updateState(RewardedAdState.loading);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (_isDisposed || loadToken != _loadToken) return;
      _isLoading = false;
      _retryCount = 0;
      _updateState(RewardedAdState.loaded);
      return;
    }

    final int loadToken = ++_loadToken;
    _isLoading = true;
    _updateState(RewardedAdState.loading);

    try {
      // Fail-closed gate: requires verified age, applied RequestConfiguration,
      // and completed MobileAds initialization before any ad request.
      final bool isReady = await _configCoordinator.ensureReadyForAdRequest();
      if (_isDisposed || loadToken != _loadToken) {
        _isLoading = false;
        return;
      }

      if (!isReady) {
        debugPrint(
          '[AdMob] RewardedAd.load blocked: Families AdMob configuration not ready.',
        );
        _isLoading = false;
        _updateState(RewardedAdState.failed);
        return;
      }

      final String adUnitId = _adUnitIdResolver();
      final int configGeneration = _configCoordinator.configGeneration;
      final AdRequest adRequest = _configCoordinator.buildAdRequest();

      await _adLoader(
        adUnitId: adUnitId,
        request: adRequest,
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            if (_isDisposed ||
                loadToken != _loadToken ||
                configGeneration != _configCoordinator.configGeneration ||
                !_configCoordinator.isReadyForAds) {
              _safeDisposeAd(ad);
              if (!_isDisposed && loadToken == _loadToken) {
                _isLoading = false;
                _updateState(RewardedAdState.failed);
              }
              return;
            }
            _disposeCurrentAd();
            _rewardedAd = ad;
            _loadedAdConfigGeneration = configGeneration;
            _isLoading = false;
            _retryCount = 0;
            _updateState(RewardedAdState.loaded);
          },
          onAdFailedToLoad: (LoadAdError error) {
            if (_isDisposed || loadToken != _loadToken) return;
            _disposeCurrentAd();
            _isLoading = false;
            debugPrint(
              '[AdMob] RewardedAd failed to load: ${error.code} - ${error.message}',
            );

            _retryCount++;
            _updateState(RewardedAdState.failed);

            if (_retryCount <= maxRetries) {
              _retryTimer?.cancel();
              _retryTimer = Timer(_retryDelayBuilder(_retryCount), () {
                if (!_isDisposed &&
                    loadToken == _loadToken &&
                    _state == RewardedAdState.failed) {
                  unawaited(loadRewardedAd());
                }
              });
            }
          },
        ),
      );
    } catch (e) {
      debugPrint('[AdMob] RewardedAd.load exception caught: $e');
      if (_isDisposed || loadToken != _loadToken) return;
      _isLoading = false;
      _updateState(RewardedAdState.failed);
    }
  }

  @override
  void clearUnconfiguredAd() {
    if (_isDisposed || _state == RewardedAdState.showing) return;
    _loadToken++;
    _retryTimer?.cancel();
    _isLoading = false;
    _disposeCurrentAd();
    _updateState(RewardedAdState.failed);
  }

  @override
  void reloadAd() {
    if (_isDisposed || _state == RewardedAdState.showing) return;
    _loadToken++;
    _retryTimer?.cancel();
    _isLoading = false;
    _retryCount = 0;
    _disposeCurrentAd();
    _updateState(RewardedAdState.initial);
    unawaited(loadRewardedAd());
  }

  @override
  Future<bool> showRewardedAd({
    required RewardType rewardType,
    required void Function(RewardType type, int amount) onUserEarnedReward,
    void Function(String error)? onAdFailedToShow,
    void Function()? onAdDismissed,
  }) async {
    if (_isDisposed) return false;

    // Prevent concurrent ad presentations.
    if (_state == RewardedAdState.showing) {
      onAdFailedToShow?.call('Another ad presentation is already in progress.');
      return false;
    }

    // 1. Desktop & Web handling (requires explicit opt-in AND verified age).
    if (!_isMobile) {
      if (!_enableDesktopSimulation) {
        onAdFailedToShow?.call(
          'Rewarded Ads are only supported on Android and iOS devices.',
        );
        return false;
      }
      if (!_configCoordinator.hasVerifiedAgeCategory) {
        onAdFailedToShow?.call('AdMob Families configuration not ready.');
        return false;
      }

      _updateState(RewardedAdState.showing);
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (_isDisposed) return false;
      onUserEarnedReward(rewardType, 1);
      _updateState(RewardedAdState.initial);
      onAdDismissed?.call();
      unawaited(loadRewardedAd());
      return true;
    }

    // 2. Fail-closed readiness and stale-ad generation check.
    if (!_configCoordinator.isReadyForAds ||
        (_rewardedAd != null &&
            _loadedAdConfigGeneration != _configCoordinator.configGeneration)) {
      _disposeCurrentAd();
      _updateState(RewardedAdState.failed);
      onAdFailedToShow?.call('Ad is not ready yet. Please try again.');
      if (_configCoordinator.hasVerifiedAgeCategory) {
        unawaited(loadRewardedAd());
      }
      return false;
    }

    final RewardedAd? ad = _rewardedAd;
    if (ad == null || _state != RewardedAdState.loaded) {
      unawaited(loadRewardedAd());
      onAdFailedToShow?.call('Ad is not ready yet. Please try again.');
      return false;
    }

    // Transfer ownership of the cached ad to this display attempt.
    _rewardedAd = null;
    _loadedAdConfigGeneration = null;
    _updateState(RewardedAdState.showing);

    bool rewardDispatched = false;
    bool terminalCallbackDispatched = false;
    bool failedToShow = false;
    bool adDisposed = false;

    void disposeShownAdOnce() {
      if (adDisposed) return;
      adDisposed = true;
      _safeDisposeAd(ad);
    }

    void finishWithFailure(String reason) {
      if (terminalCallbackDispatched) return;
      terminalCallbackDispatched = true;
      failedToShow = true;
      disposeShownAdOnce();
      if (!_isDisposed) {
        _updateState(RewardedAdState.failed);
        onAdFailedToShow?.call(reason);
        unawaited(loadRewardedAd());
      }
    }

    void finishWithDismiss() {
      if (terminalCallbackDispatched) return;
      terminalCallbackDispatched = true;
      disposeShownAdOnce();
      if (!_isDisposed) {
        _updateState(RewardedAdState.initial);
        onAdDismissed?.call();
        unawaited(loadRewardedAd());
      }
    }

    try {
      ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
        onAdDismissedFullScreenContent: (RewardedAd dismissedAd) {
          finishWithDismiss();
        },
        onAdFailedToShowFullScreenContent:
            (RewardedAd failedAd, AdError error) {
          debugPrint('[AdMob] Failed to show fullscreen content: $error');
          finishWithFailure(error.message);
        },
      );

      await ad.show(
        onUserEarnedReward: (AdWithoutView rewardedAd, RewardItem reward) {
          if (!_isDisposed && !rewardDispatched && !failedToShow) {
            rewardDispatched = true;
            onUserEarnedReward(rewardType, reward.amount.toInt());
          }
        },
      );
      return !failedToShow;
    } catch (e) {
      debugPrint('[AdMob] Exception while showing ad: $e');
      finishWithFailure('Unable to show ad: $e');
      return false;
    }
  }

  void _disposeCurrentAd() {
    final RewardedAd? current = _rewardedAd;
    _rewardedAd = null;
    _loadedAdConfigGeneration = null;
    if (current != null) {
      _safeDisposeAd(current);
    }
  }

  void _safeDisposeAd(RewardedAd ad) {
    try {
      ad.dispose();
    } catch (e) {
      debugPrint('[AdMob] Error disposing RewardedAd: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _loadToken++;
    _retryTimer?.cancel();
    _isLoading = false;
    _disposeCurrentAd();
    _stateController.close();
  }
}
