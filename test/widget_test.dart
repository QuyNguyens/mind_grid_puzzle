import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindgrid/app.dart';
import 'package:mindgrid/features/age_gate/application/age_gate_providers.dart';
import 'package:mindgrid/features/age_gate/presentation/widgets/age_gate_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryAgeStore implements AgeGateKeyValueStore {
  _InMemoryAgeStore([Map<String, String>? initial])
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

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets(
    'MindGridApp starts with neutral shell and Age Gate before age verification',
    (WidgetTester tester) async {
      final repo = AgeGateRepository(store: _InMemoryAgeStore());
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ageGateRepositoryProvider.overrideWithValue(repo),
            adMobFamiliesCoordinatorProvider.overrideWithValue(coordinator),
          ],
          child: const MindGridApp(),
        ),
      );

      // Even on the first frame, the interactive Home screen must never be rendered.
      expect(
        find.byKey(const ValueKey<String>('age_gate_neutral_shell')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('mind_grid_home_screen')),
        findsNothing,
      );
      expect(find.text('Mind Grid'), findsWidgets);

      await tester.pumpAndSettle();

      // Neutral Age Gate appears without exposing Home behind it.
      expect(find.byType(AgeGateDialog), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('mind_grid_home_screen')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'MindGridApp renders Mind Grid Home screen directly when age is already persisted',
    (WidgetTester tester) async {
      final store = _InMemoryAgeStore(<String, String>{
        AgeGateRepository.userAgeCategoryKey: AgeGateRepository.categoryChild,
        AgeGateRepository.userAgeCategoryVersionKey:
            AgeGateRepository.currentSchemaVersion.toString(),
      });
      final repo = AgeGateRepository(store: store);
      final coordinator = AdMobFamiliesConfigCoordinator(
        platformCheck: () => false,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ageGateRepositoryProvider.overrideWithValue(repo),
            adMobFamiliesCoordinatorProvider.overrideWithValue(coordinator),
          ],
          child: const MindGridApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AgeGateDialog), findsNothing);
      expect(
        find.byKey(const ValueKey<String>('mind_grid_home_screen')),
        findsOneWidget,
      );
      expect(find.text('Mind Grid'), findsWidgets);
    },
  );
}
