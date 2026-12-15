import 'package:flutter_test/flutter_test.dart';
import 'package:mindgrid/core/constants/app_constants.dart';
import 'package:mindgrid/features/age_gate/data/repositories/age_gate_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryAgeGateStore implements AgeGateKeyValueStore {
  _InMemoryAgeGateStore([Map<String, String>? initial])
      : data = Map<String, String>.from(initial ?? const <String, String>{});

  final Map<String, String> data;
  bool failOnRead = false;
  int failVersionWritesRemaining = 0;
  bool failOnWriteCategory = false;

  @override
  Future<bool> containsKey(String key) async {
    if (failOnRead) throw StateError('Simulated storage read failure');
    return data.containsKey(key);
  }

  @override
  Future<String?> getString(String key) async {
    if (failOnRead) throw StateError('Simulated storage read failure');
    return data[key];
  }

  @override
  Future<void> remove(String key) async {
    data.remove(key);
  }

  @override
  Future<void> setString(String key, String value) async {
    if (failOnWriteCategory && key == AgeGateRepository.userAgeCategoryKey) {
      throw StateError('Simulated category write failure');
    }
    if (failVersionWritesRemaining > 0 &&
        key == AgeGateRepository.userAgeCategoryVersionKey) {
      failVersionWritesRemaining--;
      throw StateError('Simulated version write failure');
    }
    data[key] = value;
  }
}

void main() {
  group('AgeGateRepository persistence & schema validation', () {
    test('first installation returns null until age is persisted', () async {
      final store = _InMemoryAgeGateStore();
      final repo = AgeGateRepository(store: store);

      expect(await repo.getVerifiedAgeCategory(), isNull);
    });

    test('persists child, teen, and older with v2 schema across restarts', () async {
      for (final category in const [
        AgeGateRepository.categoryChild,
        AgeGateRepository.categoryTeen,
        AgeGateRepository.categoryOlder,
      ]) {
        final store = _InMemoryAgeGateStore();
        final repoFirstRun = AgeGateRepository(store: store);
        await repoFirstRun.persistAgeCategory(category);

        // Simulate app restart with new repository reading same persistent store.
        final repoRestart = AgeGateRepository(store: store);
        expect(await repoRestart.getVerifiedAgeCategory(), category);
        expect(
          store.data[AgeGateRepository.userAgeCategoryVersionKey],
          AgeGateRepository.currentSchemaVersion.toString(),
        );
      }
    });

    test('corrupt, unversioned, or unsupported age values purge and return null (fail-closed)', () async {
      // 1. Corrupt category value
      final corruptStore = _InMemoryAgeGateStore({
        AgeGateRepository.userAgeCategoryKey: 'invalid_value',
        AgeGateRepository.userAgeCategoryVersionKey: '2',
      });
      final corruptRepo = AgeGateRepository(store: corruptStore);
      expect(await corruptRepo.getVerifiedAgeCategory(), isNull);
      expect(corruptStore.data.isEmpty, isTrue);

      // 2. Old v1 schema version
      final v1Store = _InMemoryAgeGateStore({
        AgeGateRepository.userAgeCategoryKey: AgeGateRepository.categoryOlder,
        AgeGateRepository.userAgeCategoryVersionKey: '1',
      });
      final v1Repo = AgeGateRepository(store: v1Store);
      expect(await v1Repo.getVerifiedAgeCategory(), isNull);
      expect(v1Store.data.isEmpty, isTrue);

      // 3. Missing version marker
      final unversionedStore = _InMemoryAgeGateStore({
        AgeGateRepository.userAgeCategoryKey: AgeGateRepository.categoryOlder,
      });
      final unversionedRepo = AgeGateRepository(store: unversionedStore);
      expect(await unversionedRepo.getVerifiedAgeCategory(), isNull);
      expect(unversionedStore.data.isEmpty, isTrue);
    });

    test('storage write failure rolls back to prior verified value or purges partial write', () async {
      final store = _InMemoryAgeGateStore();
      final repo = AgeGateRepository(store: store);

      await repo.persistAgeCategory(AgeGateRepository.categoryChild);

      // 1. Transient failure on step 3 (version write) while attempting to change to older
      //    rolls back cleanly to the previously verified 'child' value.
      store.failVersionWritesRemaining = 1;
      await expectLater(
        repo.persistAgeCategory(AgeGateRepository.categoryOlder),
        throwsStateError,
      );
      expect(
        await repo.getVerifiedAgeCategory(),
        AgeGateRepository.categoryChild,
      );

      // 2. Persistent failure (even during rollback) fails closed to null rather than
      //    leaving a partial/unverified entry readable.
      store.failVersionWritesRemaining = 10;
      await expectLater(
        repo.persistAgeCategory(AgeGateRepository.categoryOlder),
        throwsStateError,
      );
      store.failVersionWritesRemaining = 0;
      expect(await repo.getVerifiedAgeCategory(), isNull);
    });

    test('storage read error propagates instead of silently bypassing gate', () async {
      final store = _InMemoryAgeGateStore()..failOnRead = true;
      final repo = AgeGateRepository(store: store);

      await expectLater(repo.getVerifiedAgeCategory(), throwsStateError);
    });

    test('clearGameProgressPreservingAge wipes campaign progress without deleting age keys', () async {
      SharedPreferences.setMockInitialValues({
        AppConstants.keyCampaignProgress: '{"levels":{}}',
        AppConstants.keyActiveGameSession: '{"sessionId":"abc"}',
        AgeGateRepository.userAgeCategoryKey: AgeGateRepository.categoryChild,
        AgeGateRepository.userAgeCategoryVersionKey: '2',
      });
      final prefs = await SharedPreferences.getInstance();

      await AgeGateRepository.clearGameProgressPreservingAge(prefs);

      expect(prefs.getString(AppConstants.keyCampaignProgress), isNull);
      expect(prefs.getString(AppConstants.keyActiveGameSession), isNull);
      expect(
        prefs.getString(AgeGateRepository.userAgeCategoryKey),
        AgeGateRepository.categoryChild,
      );
      expect(
        prefs.getString(AgeGateRepository.userAgeCategoryVersionKey),
        '2',
      );
    });
  });
}
