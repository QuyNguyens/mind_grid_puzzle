import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ads/application/admob_families_config_coordinator.dart';
import '../data/repositories/age_gate_repository.dart';

export '../../ads/application/admob_families_config_coordinator.dart';
export '../../ads/application/ump_consent_service.dart';
export '../data/repositories/age_gate_repository.dart';

/// Provider supplying the [AgeGateRepository] for Mind Grid.
final ageGateRepositoryProvider = Provider<AgeGateRepository>((ref) {
  return AgeGateRepository();
});

/// Provider supplying the process-wide [AdMobFamiliesConfigCoordinator].
final adMobFamiliesCoordinatorProvider =
    Provider<AdMobFamiliesConfigCoordinator>((ref) {
  return AdMobFamiliesConfigCoordinator.instance;
});
