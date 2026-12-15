import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:mindgrid/features/ads/application/admob_families_config_coordinator.dart';
import 'package:mindgrid/features/ads/application/ump_consent_service.dart';
import 'package:mindgrid/features/ads/data/services/admob_rewarded_ad_service.dart';
import 'package:mindgrid/features/ads/domain/services/admob_config.dart';
import 'package:mindgrid/features/ads/domain/services/rewarded_ad_service.dart';
import 'package:mindgrid/features/age_gate/data/repositories/age_gate_repository.dart';
import 'package:mindgrid/main.dart';

class _MapStore implements AgeGateKeyValueStore {
  _MapStore([Map<String, String>? initial])
      : values = Map<String, String>.from(initial ?? const <String, String>{});

  final Map<String, String> values;

  @override
  Future<bool> containsKey(String key) async => values.containsKey(key);

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> remove(String key) async => values.remove(key);

  @override
  Future<void> setString(String key, String value) async => values[key] = value;
}

class _FakeUmpGateway implements UmpConsentGateway {
  _FakeUmpGateway({
    this.canRequestAdsValue = true,
    this.consentStatusValue = ConsentStatus.obtained,
    this.privacyStatusValue = PrivacyOptionsRequirementStatus.notRequired,
    this.throwOnInfoUpdate = false,
  });

  bool canRequestAdsValue;
  ConsentStatus consentStatusValue;
  PrivacyOptionsRequirementStatus privacyStatusValue;
  bool throwOnInfoUpdate;
  void Function()? onPrivacyOptionsShown;

  int infoUpdateCalls = 0;
  int loadAndShowFormCalls = 0;
  int showPrivacyOptionsCalls = 0;

  @override
  Future<void> requestConsentInfoUpdate(ConsentRequestParameters params) async {
    infoUpdateCalls++;
    if (throwOnInfoUpdate) {
      throw StateError('Simulated UMP network failure');
    }
  }

  @override
  Future<FormError?> loadAndShowConsentFormIfRequired() async {
    loadAndShowFormCalls++;
    return null;
  }

  @override
  Future<FormError?> showPrivacyOptionsForm() async {
    showPrivacyOptionsCalls++;
    onPrivacyOptionsShown?.call();
    return null;
  }

  @override
  Future<bool> canRequestAds() async => canRequestAdsValue;

  @override
  Future<ConsentStatus> getConsentStatus() async => consentStatusValue;

  @override
  Future<PrivacyOptionsRequirementStatus>
      getPrivacyOptionsRequirementStatus() async => privacyStatusValue;
}

class _FakeRewardedAd extends Fake implements RewardedAd {
  _FakeRewardedAd({
    this.rewardCountToEmit = 1,
    this.dismissAfterShow = true,
  });

  final int rewardCountToEmit;
  final bool dismissAfterShow;

  int showCount = 0;
  int disposeCount = 0;

  @override
  FullScreenContentCallback<RewardedAd>? fullScreenContentCallback;

  @override
  Future<void> show({
    required OnUserEarnedRewardCallback onUserEarnedReward,
  }) async {
    showCount++;
    for (int i = 0; i < rewardCountToEmit; i++) {
      onUserEarnedReward(this, RewardItem(1, 'reward'));
    }
    if (dismissAfterShow) {
      fullScreenContentCallback?.onAdDismissedFullScreenContent?.call(this);
    }
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }
}

void main() {
  group('AdMobFamiliesConfigCoordinator & UMP Consent', () {
    test('maps child and teen to AgeRestrictedTreatment.child + MaxAdContentRating.g + nonPersonalizedAds without running UMP', () async {
      for (final category in const [
        AgeGateRepository.categoryChild,
        AgeGateRepository.categoryTeen,
      ]) {
        final appliedConfigs = <RequestConfiguration>[];
        final callOrder = <String>[];
        final umpGateway = _FakeUmpGateway();

        final coordinator = AdMobFamiliesConfigCoordinator(
          platformCheck: () => true,
          umpConsentService: UmpConsentService(
            gateway: umpGateway,
            platformCheck: () => true,
          ),
          configUpdater: (config) async {
            callOrder.add('config');
            appliedConfigs.add(config);
          },
          sdkInitializer: () async {
            callOrder.add('init');
          },
        );

        final result =
            await coordinator.applyConfiguration(ageCategory: category);
        expect(result.success, isTrue);
        expect(result.appliedTreatment, AgeRestrictedTreatment.child);
        expect(appliedConfigs.single.maxAdContentRating, MaxAdContentRating.g);
        expect(
          appliedConfigs.single.ageRestrictedTreatment,
          AgeRestrictedTreatment.child,
        );
        expect(coordinator.buildAdRequest().nonPersonalizedAds, isTrue);

        // Calling gatherAdultConsentIfNeeded for child/teen must never invoke UMP.
        final consent = await coordinator.gatherAdultConsentIfNeeded();
        expect(consent.canRequestAds, isTrue);
        expect(umpGateway.infoUpdateCalls, 0);
        expect(umpGateway.loadAndShowFormCalls, 0);

        final initialized = await coordinator.initializeMobileAds();
        expect(initialized, isTrue);
        expect(callOrder, ['config', 'init']);
      }
    });

    test('older requires UMP consent before MobileAds.initialize and AdRequest; denied/error UMP disables ads safely', () async {
      final appliedConfigs = <RequestConfiguration>[];
      int initCalls = 0;
      final umpGateway = _FakeUmpGateway(
        canRequestAdsValue: false,
        consentStatusValue: ConsentStatus.required,
        privacyStatusValue: PrivacyOptionsRequirementStatus.required,
      );

      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        umpConsentService: UmpConsentService(
          gateway: umpGateway,
          platformCheck: () => true,
        ),
        configUpdater: (config) async => appliedConfigs.add(config),
        sdkInitializer: () async => initCalls++,
      );

      final result = await coordinator.applyConfiguration(
        ageCategory: AgeGateRepository.categoryOlder,
      );
      expect(result.success, isTrue);
      expect(result.appliedTreatment, AgeRestrictedTreatment.unspecified);
      expect(appliedConfigs.single.maxAdContentRating, MaxAdContentRating.g);

      // Before UMP consent resolves, adult user cannot initialize ads yet.
      expect(coordinator.isConsentPermittingAds, isFalse);
      expect(await coordinator.initializeMobileAds(), isFalse);
      expect(initCalls, 0);

      // UMP returns canRequestAds == false (denied/restricted): ads stay disabled cleanly.
      final deniedResult = await coordinator.gatherAdultConsentIfNeeded();
      expect(deniedResult.canRequestAds, isFalse);
      expect(coordinator.isPrivacyOptionsRequired, isTrue);
      expect(coordinator.isReadyForAds, isFalse);
      expect(await coordinator.initializeMobileAds(), isFalse);
      expect(initCalls, 0);

      // User updates privacy options to grant consent -> configGeneration bumps & init succeeds.
      final genBefore = coordinator.configGeneration;
      umpGateway.onPrivacyOptionsShown = () {
        umpGateway.canRequestAdsValue = true;
        umpGateway.consentStatusValue = ConsentStatus.obtained;
      };
      final updatedConsent = await coordinator.showAdultPrivacyOptions();
      expect(updatedConsent.canRequestAds, isTrue);
      expect(coordinator.configGeneration, greaterThan(genBefore));
      expect(await coordinator.initializeMobileAds(), isTrue);
      expect(initCalls, 1);
      expect(coordinator.isReadyForAds, isTrue);
      expect(coordinator.buildAdRequest().nonPersonalizedAds, isNull);
    });

    test('UMP error fails closed without throwing and does not initialize MobileAds', () async {
      int initCalls = 0;
      final umpGateway = _FakeUmpGateway(
        canRequestAdsValue: false,
        consentStatusValue: ConsentStatus.unknown,
        throwOnInfoUpdate: true,
      );
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        umpConsentService: UmpConsentService(
          gateway: umpGateway,
          platformCheck: () => true,
        ),
        configUpdater: (_) async {},
        sdkInitializer: () async => initCalls++,
      );

      await coordinator.applyConfiguration(
        ageCategory: AgeGateRepository.categoryOlder,
      );
      final consent = await coordinator.gatherAdultConsentIfNeeded();
      expect(consent.canRequestAds, isFalse);
      expect(consent.errorMessage, isNotNull);
      expect(await coordinator.initializeMobileAds(), isFalse);
      expect(initCalls, 0);
    });

    test('unknown or corrupt age fails closed with zero SDK or UMP calls and defaults to child-safe treatment', () async {
      int configCalls = 0;
      int initCalls = 0;
      final umpGateway = _FakeUmpGateway();

      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        umpConsentService: UmpConsentService(
          gateway: umpGateway,
          platformCheck: () => true,
        ),
        configUpdater: (_) async => configCalls++,
        sdkInitializer: () async => initCalls++,
      );

      final res = await coordinator.applyConfiguration(ageCategory: null);
      expect(res.success, isFalse);
      expect(res.appliedTreatment, AgeRestrictedTreatment.child);
      expect(coordinator.isReadyForAds, isFalse);
      expect(coordinator.buildAdRequest().nonPersonalizedAds, isTrue);

      final consent = await coordinator.gatherAdultConsentIfNeeded();
      expect(consent.canRequestAds, isFalse);
      final initialized = await coordinator.initializeMobileAds();
      expect(initialized, isFalse);
      expect(configCalls, 0);
      expect(initCalls, 0);
      expect(umpGateway.infoUpdateCalls, 0);
    });

    test('prevents duplicate MobileAds SDK initialization across concurrent callers', () async {
      int initCalls = 0;
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        configUpdater: (_) async {},
        sdkInitializer: () async {
          initCalls++;
          await Future<void>.delayed(const Duration(milliseconds: 30));
        },
      );

      await coordinator.applyConfiguration(
        ageCategory: AgeGateRepository.categoryChild,
      );
      final results = await Future.wait<bool>([
        coordinator.initializeMobileAds(),
        coordinator.initializeMobileAds(),
        coordinator.initializeMobileAds(),
      ]);

      expect(results, [true, true, true]);
      expect(initCalls, 1);
    });
  });

  group('Startup bootstrap & AdMobRewardedAdService gating', () {
    test('bootstrapAgeAndAdMob performs zero AdMob calls when age is missing or corrupt', () async {
      int configCalls = 0;
      int initCalls = 0;

      final repo = AgeGateRepository(store: _MapStore());
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        configUpdater: (_) async => configCalls++,
        sdkInitializer: () async => initCalls++,
      );

      await bootstrapAgeAndAdMob(
        ageGateRepository: repo,
        coordinator: coordinator,
      );

      expect(configCalls, 0);
      expect(initCalls, 0);
      expect(coordinator.isReadyForAds, isFalse);
    });

    test('bootstrapAgeAndAdMob with persisted child/teen configures RequestConfiguration before MobileAds.initialize', () async {
      for (final category in const [
        AgeGateRepository.categoryChild,
        AgeGateRepository.categoryTeen,
      ]) {
        final callOrder = <String>[];
        final store = _MapStore(<String, String>{
          AgeGateRepository.userAgeCategoryKey: category,
          AgeGateRepository.userAgeCategoryVersionKey:
              AgeGateRepository.currentSchemaVersion.toString(),
        });
        final repo = AgeGateRepository(store: store);
        final coordinator = AdMobFamiliesConfigCoordinator(
          platformCheck: () => true,
          configUpdater: (_) async => callOrder.add('config'),
          sdkInitializer: () async => callOrder.add('init'),
        );

        await bootstrapAgeAndAdMob(
          ageGateRepository: repo,
          coordinator: coordinator,
        );
        // Join the single-flight non-blocking SDK init triggered by bootstrap.
        final bool initialized = await coordinator.initializeMobileAds();

        expect(initialized, isTrue);
        expect(callOrder, ['config', 'init']);
        expect(coordinator.isReadyForAds, isTrue);
        expect(coordinator.targetAgeCategory, category);
      }
    });

    test('bootstrapAgeAndAdMob with persisted older applies RequestConfiguration and defers MobileAds.initialize until UMP consent', () async {
      final callOrder = <String>[];
      final store = _MapStore(<String, String>{
        AgeGateRepository.userAgeCategoryKey: AgeGateRepository.categoryOlder,
        AgeGateRepository.userAgeCategoryVersionKey:
            AgeGateRepository.currentSchemaVersion.toString(),
      });
      final repo = AgeGateRepository(store: store);
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        configUpdater: (_) async => callOrder.add('config'),
        sdkInitializer: () async => callOrder.add('init'),
      );

      await bootstrapAgeAndAdMob(
        ageGateRepository: repo,
        coordinator: coordinator,
      );

      expect(callOrder, ['config']);
      expect(coordinator.isConfigured, isTrue);
      expect(coordinator.isMobileAdsInitialized, isFalse);
      expect(coordinator.isReadyForAds, isFalse);
    });

    test('AdMobRewardedAdService blocks ad load before age resolution and loads with nonPersonalizedAds for child', () async {
      final loadedRequests = <AdRequest>[];
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        configUpdater: (_) async {},
        sdkInitializer: () async {},
      );

      final service = AdMobRewardedAdService(
        configCoordinator: coordinator,
        platformCheck: () => true,
        adUnitIdResolver: () => AdMobConfig.testRewardedAdUnitId,
        adLoader: ({
          required String adUnitId,
          required AdRequest request,
          required RewardedAdLoadCallback rewardedAdLoadCallback,
        }) async {
          loadedRequests.add(request);
        },
      );

      // 1. Before age resolution: blocked, zero ad loader calls.
      await service.loadRewardedAd();
      expect(loadedRequests, isEmpty);
      expect(service.state, RewardedAdState.failed);

      // 2. After child verification + init: loads with nonPersonalizedAds = true.
      await coordinator.applyConfiguration(
        ageCategory: AgeGateRepository.categoryChild,
      );
      await coordinator.initializeMobileAds();
      service.reloadAd();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(loadedRequests.length, 1);
      expect(loadedRequests.single.nonPersonalizedAds, isTrue);

      service.dispose();
    });

    test('disposes stale cached ad when configGeneration changes and refuses to show it', () async {
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        configUpdater: (_) async {},
        sdkInitializer: () async {},
      );
      await coordinator.applyConfiguration(
        ageCategory: AgeGateRepository.categoryChild,
      );
      await coordinator.initializeMobileAds();

      final staleAd = _FakeRewardedAd();
      int loadCalls = 0;

      final service = AdMobRewardedAdService(
        configCoordinator: coordinator,
        platformCheck: () => true,
        adUnitIdResolver: () => AdMobConfig.testRewardedAdUnitId,
        adLoader: ({
          required String adUnitId,
          required AdRequest request,
          required RewardedAdLoadCallback rewardedAdLoadCallback,
        }) async {
          loadCalls++;
          if (loadCalls == 1) {
            rewardedAdLoadCallback.onAdLoaded(staleAd);
          }
        },
      );

      await service.loadRewardedAd();
      expect(service.isAdLoaded, isTrue);

      // Mutate configuration generation (e.g., age or consent update).
      await coordinator.applyConfiguration(
        ageCategory: AgeGateRepository.categoryTeen,
      );
      expect(service.isAdLoaded, isFalse);

      String? showError;
      final shown = await service.showRewardedAd(
        rewardType: RewardType.extraHint,
        onUserEarnedReward: (_, _) => fail('Stale ad must never grant reward'),
        onAdFailedToShow: (err) => showError = err,
      );

      expect(shown, isFalse);
      expect(showError, isNotNull);
      expect(staleAd.showCount, 0);
      expect(staleAd.disposeCount, 1);

      service.dispose();
    });

    test('executes rewarded ad and dispatches reward strictly once before disposal', () async {
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => true,
        configUpdater: (_) async {},
        sdkInitializer: () async {},
      );
      await coordinator.applyConfiguration(
        ageCategory: AgeGateRepository.categoryChild,
      );
      await coordinator.initializeMobileAds();

      final fakeAd = _FakeRewardedAd(rewardCountToEmit: 2, dismissAfterShow: true);
      int loadCalls = 0;

      final service = AdMobRewardedAdService(
        configCoordinator: coordinator,
        platformCheck: () => true,
        adUnitIdResolver: () => AdMobConfig.testRewardedAdUnitId,
        adLoader: ({
          required String adUnitId,
          required AdRequest request,
          required RewardedAdLoadCallback rewardedAdLoadCallback,
        }) async {
          loadCalls++;
          if (loadCalls == 1) {
            rewardedAdLoadCallback.onAdLoaded(fakeAd);
          }
        },
      );

      await service.loadRewardedAd();
      expect(service.isAdLoaded, isTrue);

      final rewards = <(RewardType, int)>[];
      int dismissCount = 0;

      final shown = await service.showRewardedAd(
        rewardType: RewardType.extraHint,
        onUserEarnedReward: (type, amount) => rewards.add((type, amount)),
        onAdFailedToShow: (err) => fail('Unexpected failure: $err'),
        onAdDismissed: () => dismissCount++,
      );

      expect(shown, isTrue);
      expect(fakeAd.showCount, 1);
      expect(fakeAd.disposeCount, 1);
      expect(rewards, [(RewardType.extraHint, 1)]);
      expect(dismissCount, 1);

      service.dispose();
    });
  });

  group('AdMobConfig production fail-closed guards', () {
    test('rejects Google sample IDs and missing IDs in release/production mode', () {
      expect(
        () => AdMobConfig.resolveRewardedAdUnitId(
          isReleaseMode: true,
          isProductionEnv: false,
        ),
        throwsStateError,
      );
      expect(
        () => AdMobConfig.resolveRewardedAdUnitId(
          isReleaseMode: true,
          isProductionEnv: true,
          envUnitIdOverride: AdMobConfig.testRewardedAdUnitId,
        ),
        throwsStateError,
      );
      expect(
        () => AdMobConfig.resolveAndroidAppId(
          isReleaseMode: true,
          isProductionEnv: true,
          envAppIdOverride: AdMobConfig.testAndroidAppId,
        ),
        throwsStateError,
      );
      expect(
        () => AdMobConfig.validateAndResolveRewardedUnitId(
          isAndroid: true,
          isReleaseMode: true,
          isProductionEnv: true,
          envAppIdOverride: AdMobConfig.testAndroidAppId,
          envUnitIdOverride: 'ca-app-pub-1234567890123456/9876543210',
        ),
        throwsStateError,
      );
    });

    test('accepts valid non-sample production IDs when ADMOB_ENV_PRODUCTION=true', () {
      expect(
        AdMobConfig.resolveAndroidAppId(
          isReleaseMode: true,
          isProductionEnv: true,
          envAppIdOverride: 'ca-app-pub-1234567890123456~1234567890',
        ),
        'ca-app-pub-1234567890123456~1234567890',
      );
      expect(
        AdMobConfig.resolveRewardedAdUnitId(
          isReleaseMode: true,
          isProductionEnv: true,
          envUnitIdOverride: 'ca-app-pub-1234567890123456/9876543210',
        ),
        'ca-app-pub-1234567890123456/9876543210',
      );
      expect(
        AdMobConfig.validateAndResolveRewardedUnitId(
          isAndroid: true,
          isReleaseMode: true,
          isProductionEnv: true,
          envAppIdOverride: 'ca-app-pub-1234567890123456~1234567890',
          envUnitIdOverride: 'ca-app-pub-1234567890123456/9876543210',
        ),
        'ca-app-pub-1234567890123456/9876543210',
      );
    });
  });
}
