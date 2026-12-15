import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'features/ads/application/admob_families_config_coordinator.dart';
import 'features/age_gate/data/repositories/age_gate_repository.dart';
import 'features/settings/application/locale_notifier.dart';

/// Reads persisted age verification and prepares Families-compliant AdMob
/// configuration before launching the widget tree.
///
/// Startup sequence:
/// 1. Read verified age category from isolated persistent storage.
/// 2. If missing, invalid, corrupt, or unreadable: perform ZERO UMP or MobileAds calls.
/// 3. If valid (`'child'`, `'teen'`, or `'older'`): await
///    [AdMobFamiliesConfigCoordinator.applyConfiguration] so [RequestConfiguration]
///    is guaranteed applied strictly BEFORE SDK initialization.
/// 4. If `'child'` or `'teen'` and configuration succeeds: trigger
///    [AdMobFamiliesConfigCoordinator.initializeMobileAds] asynchronously.
/// 5. If `'older'` (18+): defer Google UMP / GDPR consent form presentation and
///    [MobileAds.instance.initialize] until the Flutter UI / Android Activity is
///    mounted, ensuring no personalized ad request occurs prior to consent resolution.
Future<void> bootstrapAgeAndAdMob({
  AgeGateRepository? ageGateRepository,
  AdMobFamiliesConfigCoordinator? coordinator,
}) async {
  String? storedAgeCategory;
  try {
    final AgeGateRepository repo = ageGateRepository ?? AgeGateRepository();
    storedAgeCategory = await repo.getVerifiedAgeCategory();
  } catch (e) {
    debugPrint('[AgeGate] Startup read failed; deferring AdMob init: $e');
    storedAgeCategory = null;
  }

  if (AgeGateRepository.isValidCategory(storedAgeCategory)) {
    final AdMobFamiliesConfigCoordinator activeCoordinator =
        coordinator ?? AdMobFamiliesConfigCoordinator.instance;
    final AdMobConfigResult configResult = await activeCoordinator
        .applyConfiguration(ageCategory: storedAgeCategory);
    if (configResult.success) {
      if (storedAgeCategory == AgeGateRepository.categoryOlder) {
        debugPrint(
          '[AdMob] Adult age verified; deferring UMP consent & SDK init until Activity mounts.',
        );
      } else {
        unawaited(activeCoordinator.initializeMobileAds());
      }
    } else {
      debugPrint(
        '[AdMob] Deferring SDK initialization until Families configuration succeeds: '
        '${configResult.errorMessage}',
      );
    }
  } else {
    debugPrint(
      '[AdMob] Deferring SDK initialization until Age Gate verification completes.',
    );
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize essential local storage for campaign progress & preferences.
  SharedPreferences? sharedPreferences;
  try {
    sharedPreferences = await SharedPreferences.getInstance();
  } catch (e) {
    debugPrint('[Mind Grid] SharedPreferences initialization failed: $e');
  }

  // 2. Read persisted age category and configure AdMob strictly before SDK init.
  //    Zero MobileAds or UMP calls occur if age is missing, corrupt, or unreadable.
  await bootstrapAgeAndAdMob();

  runApp(
    ProviderScope(
      overrides: [
        if (sharedPreferences != null)
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
      ],
      child: const MindGridApp(),
    ),
  );
}
