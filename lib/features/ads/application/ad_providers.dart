import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../age_gate/application/age_gate_providers.dart';
import '../data/services/admob_rewarded_ad_service.dart';
import '../domain/services/rewarded_ad_service.dart';

export '../domain/services/admob_config.dart';
export '../domain/services/rewarded_ad_service.dart';

/// Provider exposing the singleton [RewardedAdService] instance.
///
/// Strictly fail-closed: only preloads a rewarded ad when
/// [AdMobFamiliesConfigCoordinator] has verified age, applied
/// `RequestConfiguration`, and initialized the Mobile Ads SDK.
final rewardedAdServiceProvider = Provider<RewardedAdService>((ref) {
  final coordinator = ref.watch(adMobFamiliesCoordinatorProvider);
  final service = AdMobRewardedAdService(configCoordinator: coordinator);
  if (coordinator.isReadyForAds) {
    unawaited(service.loadRewardedAd());
  }
  ref.onDispose(() => service.dispose());
  return service;
});

/// StreamProvider exposing the live lifecycle state of Rewarded Ads.
final rewardedAdStateProvider = StreamProvider<RewardedAdState>((ref) {
  final service = ref.watch(rewardedAdServiceProvider);
  return service.stateStream;
});
