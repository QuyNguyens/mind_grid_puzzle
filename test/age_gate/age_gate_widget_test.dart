import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mindgrid/app.dart';
import 'package:mindgrid/features/age_gate/application/age_gate_providers.dart';
import 'package:mindgrid/features/age_gate/presentation/widgets/age_gate_dialog.dart';
import 'package:mindgrid/features/campaign/presentation/screens/chapter_selection_screen.dart';
import 'package:mindgrid/l10n/app_localizations.dart';
import 'package:mindgrid/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAgeStore implements AgeGateKeyValueStore {
  _TestAgeStore({
    this.failRead = false,
    this.failWrite = false,
    this.writeCompleter,
    Map<String, String>? initial,
  }) : data = Map<String, String>.from(initial ?? const <String, String>{});

  final Map<String, String> data;
  bool failRead;
  bool failWrite;
  Completer<void>? writeCompleter;

  @override
  Future<bool> containsKey(String key) async {
    if (failRead) throw StateError('read error');
    return data.containsKey(key);
  }

  @override
  Future<String?> getString(String key) async {
    if (failRead) throw StateError('read error');
    return data[key];
  }

  @override
  Future<void> remove(String key) async => data.remove(key);

  @override
  Future<void> setString(String key, String value) async {
    if (writeCompleter != null) {
      await writeCompleter!.future;
    }
    if (failWrite) throw StateError('write error');
    data[key] = value;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('no Home visibility before age verification; first install shows Age Gate and persists child', (tester) async {
    final store = _TestAgeStore();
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

    // Frame 1 (prior to postFrameCallback): neutral shell only, NEVER Home.
    expect(
      find.byKey(const ValueKey<String>('age_gate_neutral_shell')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );

    await tester.pumpAndSettle();

    // Neutral Age Gate appears with 3 options and Home is STILL not rendered.
    expect(find.byType(AgeGateDialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey<String>('age_option_under_16')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('age_option_16_to_17')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('age_option_18_or_older')), findsOneWidget);

    // Selecting 'Under 16' persists 'child', dismisses dialog, and renders Home.
    await tester.tap(find.byKey(const ValueKey<String>('age_option_under_16')));
    await tester.pumpAndSettle();

    expect(find.byType(AgeGateDialog), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsOneWidget,
    );
    expect(await repo.getVerifiedAgeCategory(), AgeGateRepository.categoryChild);
  });

  testWidgets('AgeGateDialog rejects system Back / maybePop and never exposes Home', (tester) async {
    final store = _TestAgeStore();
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

    expect(find.byType(AgeGateDialog), findsOneWidget);

    final BuildContext dialogContext = tester.element(find.byType(AgeGateDialog));
    // Navigator.maybePop returns true because PopScope(canPop: false) intercepts
    // and consumes the pop request; the dialog MUST remain mounted and unbypassed.
    await Navigator.of(dialogContext).maybePop();
    await tester.pumpAndSettle();

    expect(find.byType(AgeGateDialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );

    // Simulate Android system Back button press via WidgetsBinding.handlePopRoute.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.byType(AgeGateDialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );
    expect(await repo.getVerifiedAgeCategory(), isNull);
  });

  testWidgets('Age Gate timeout rejects late-completing persistence callback and allows clean retry', (tester) async {
    final slowWrite = Completer<void>();
    final store = _TestAgeStore(writeCompleter: slowWrite);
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
        child: MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ChapterSelectionScreen(
            ageGateSaveTimeout: Duration(milliseconds: 60),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AgeGateDialog), findsOneWidget);

    // Tap '16–17' while storage hangs past the 60ms timeout.
    await tester.tap(find.byKey(const ValueKey<String>('age_option_16_to_17')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();

    // Timeout triggers error banner and keeps gate open (Home still absent).
    expect(find.byType(AgeGateDialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('age_gate_error_banner')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );

    // Late completion of the timed-out write MUST NOT dismiss the gate or navigate to Home.
    store.writeCompleter = null;
    slowWrite.complete();
    await tester.pumpAndSettle();

    expect(find.byType(AgeGateDialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );

    // Subsequent retry succeeds cleanly and opens Home.
    await tester.tap(find.byKey(const ValueKey<String>('age_option_16_to_17')));
    await tester.pumpAndSettle();

    expect(find.byType(AgeGateDialog), findsNothing);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsOneWidget,
    );
    expect(await repo.getVerifiedAgeCategory(), AgeGateRepository.categoryTeen);
  });

  testWidgets('storage write failure keeps Age Gate open with retry error banner', (tester) async {
    final store = _TestAgeStore(failWrite: true);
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

    await tester.tap(find.byKey(const ValueKey<String>('age_option_18_or_older')));
    await tester.pumpAndSettle();

    // Gate must remain visible and display error banner; Home stays absent.
    expect(find.byType(AgeGateDialog), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('age_gate_error_banner')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );
  });

  testWidgets('storage read failure displays retry dialog and keeps game blocked', (tester) async {
    final store = _TestAgeStore(failRead: true);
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

    expect(find.byKey(const ValueKey<String>('storage_error_retry_button')), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('mind_grid_home_screen')),
      findsNothing,
    );
  });
}
