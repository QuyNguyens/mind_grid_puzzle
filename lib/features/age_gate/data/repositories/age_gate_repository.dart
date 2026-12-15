import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Minimal key-value storage contract used by [AgeGateRepository].
///
/// Enables:
/// 1. Physical isolation of age verification data in Android Preferences
///    DataStore (`SharedPreferencesAsync` -> `files/datastore/FlutterSharedPreferences.preferences_pb`)
///    so Android Auto Backup can exclude age verification without disabling
///    unrelated game progress backup in legacy `FlutterSharedPreferences.xml`.
/// 2. Deterministic error injection and rollback testing in unit tests.
abstract class AgeGateKeyValueStore {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
  Future<bool> containsKey(String key);
}

/// Default production store backed by [SharedPreferencesAsync].
///
/// On Android (`shared_preferences_android`), [SharedPreferencesAsync] writes
/// to Preferences DataStore (`files/datastore/FlutterSharedPreferences.preferences_pb`),
/// separate from legacy `SharedPreferences.getInstance()` (`FlutterSharedPreferences.xml`)
/// used for Mind Grid campaign progress.
class SharedPreferencesAsyncAgeGateStore implements AgeGateKeyValueStore {
  SharedPreferencesAsyncAgeGateStore([SharedPreferencesAsync? prefs])
      : _prefs = prefs ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  @override
  Future<void> remove(String key) => _prefs.remove(key);

  @override
  Future<bool> containsKey(String key) => _prefs.containsKey(key);
}

/// Legacy [SharedPreferences] store adapter used in headless widget/unit tests
/// where `SharedPreferences.setMockInitialValues` registers only the legacy
/// platform channel, or when an explicit [SharedPreferences] instance is injected.
class LegacySharedPreferencesAgeGateStore implements AgeGateKeyValueStore {
  LegacySharedPreferencesAgeGateStore({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  @override
  Future<String?> getString(String key) async {
    final SharedPreferences prefs = await _prefsProvider();
    return prefs.getString(key);
  }

  @override
  Future<void> setString(String key, String value) async {
    final SharedPreferences prefs = await _prefsProvider();
    final bool ok = await prefs.setString(key, value);
    if (!ok) {
      throw StateError('Failed to persist SharedPreferences key: $key');
    }
  }

  @override
  Future<void> remove(String key) async {
    final SharedPreferences prefs = await _prefsProvider();
    final bool ok = await prefs.remove(key);
    if (!ok) {
      throw StateError('Failed to remove SharedPreferences key: $key');
    }
  }

  @override
  Future<bool> containsKey(String key) async {
    final SharedPreferences prefs = await _prefsProvider();
    return prefs.containsKey(key);
  }
}

/// Repository managing persistent neutral age verification for Google Play
/// Families & AdMob compliance in Mind Grid.
///
/// Maintains exactly three distinct stored age categories:
/// - `'child'`: under 16 years old
/// - `'teen'`: 16–17 years old
/// - `'older'`: 18 years and above
///
/// Guarantees:
/// - Schema version validation (`currentSchemaVersion == 2`).
/// - 3-step crash-safe commit order (invalidate version -> write category -> write version)
///   with explicit rollback on write failure so partial writes are never accepted.
/// - Automatic detection and cleanup of invalid, corrupt, or unversioned entries.
/// - Fail-closed retrieval returning `null` for missing/corrupt data.
class AgeGateRepository {
  AgeGateRepository({AgeGateKeyValueStore? store})
      : _store = store ?? _createDefaultStore();

  /// Convenience factory binding directly to a [SharedPreferences] provider.
  factory AgeGateRepository.fromLegacySharedPreferences({
    Future<SharedPreferences> Function()? prefsProvider,
  }) {
    return AgeGateRepository(
      store: LegacySharedPreferencesAgeGateStore(prefsProvider: prefsProvider),
    );
  }

  /// Stored age category constants (distinct, never merged).
  static const String categoryChild = 'child';
  static const String categoryTeen = 'teen';
  static const String categoryOlder = 'older';

  /// Persistent storage key for the verified age category.
  static const String userAgeCategoryKey = 'mindgrid_user_age_category';

  /// Persistent storage key for the age classification schema version.
  static const String userAgeCategoryVersionKey =
      'mindgrid_user_age_category_version';

  /// Schema version 2: three-tier `'child'` (<16), `'teen'` (16–17), `'older'` (18+).
  static const int currentSchemaVersion = 2;

  /// Keys that must NEVER be deleted by in-game progress reset operations.
  static const Set<String> protectedKeys = <String>{
    userAgeCategoryKey,
    userAgeCategoryVersionKey,
  };

  final AgeGateKeyValueStore _store;

  // Serializes read/write operations to eliminate race conditions.
  Future<dynamic> _operationQueue = Future<void>.value();

  static AgeGateKeyValueStore _createDefaultStore() {
    try {
      return SharedPreferencesAsyncAgeGateStore();
    } on StateError {
      // Headless Flutter test bindings without SharedPreferencesAsyncPlatform
      // fall back to legacy SharedPreferences mock store.
      return LegacySharedPreferencesAgeGateStore();
    }
  }

  Future<T> _synchronized<T>(Future<T> Function() action) {
    final Completer<T> completer = Completer<T>();
    _operationQueue = _operationQueue.then((_) async {
      try {
        final T result = await action();
        completer.complete(result);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  /// Returns `true` strictly for recognized v2 age categories.
  static bool isValidCategory(String? category) {
    return category == categoryChild ||
        category == categoryTeen ||
        category == categoryOlder;
  }

  /// Reads and validates the persisted age category.
  ///
  /// Returns `'child'`, `'teen'`, or `'older'` only when BOTH a valid category
  /// and a valid [currentSchemaVersion] commit marker exist.
  ///
  /// Automatically purges orphaned version keys, missing-version entries,
  /// unsupported schema versions, and invalid/corrupt category strings, then
  /// returns `null` (fail-closed).
  ///
  /// Storage I/O errors propagate to the caller so the UI blocks gameplay and
  /// displays a retry prompt.
  Future<String?> getVerifiedAgeCategory() {
    return _synchronized(() async {
      final String? rawVersion =
          await _store.getString(userAgeCategoryVersionKey);
      final String? category = await _store.getString(userAgeCategoryKey);

      if (category == null) {
        if (rawVersion != null ||
            await _store.containsKey(userAgeCategoryVersionKey)) {
          await _store.remove(userAgeCategoryVersionKey);
        }
        return null;
      }

      final int? parsedVersion = int.tryParse(rawVersion ?? '');
      if (parsedVersion == null || parsedVersion != currentSchemaVersion) {
        await _purgeKeys();
        return null;
      }

      if (isValidCategory(category)) {
        return category;
      }

      await _purgeKeys();
      return null;
    });
  }

  /// Atomically persists [category] with [currentSchemaVersion] commit marker.
  ///
  /// 3-step crash-safe commit order:
  /// 1. Remove version key so partial writes cannot be read as verified.
  /// 2. Write validated age category.
  /// 3. Write schema version commit marker.
  ///
  /// If any step fails, rolls back to the previously valid persisted pair (or
  /// purges partial writes) and rethrows so the Age Gate remains locked.
  Future<void> persistAgeCategory(String category) {
    if (!isValidCategory(category)) {
      throw ArgumentError.value(category, 'category', 'Invalid age category');
    }

    return _synchronized(() async {
      final String? previousCategory =
          await _store.getString(userAgeCategoryKey);
      final String? previousVersion =
          await _store.getString(userAgeCategoryVersionKey);

      try {
        await _store.remove(userAgeCategoryVersionKey);
        await _store.setString(userAgeCategoryKey, category);
        await _store.setString(
          userAgeCategoryVersionKey,
          currentSchemaVersion.toString(),
        );
      } catch (e) {
        debugPrint('[AgeGate] persistAgeCategory failed: $e. Rolling back.');
        await _rollback(
          previousCategory: previousCategory,
          previousVersion: previousVersion,
        );
        rethrow;
      }
    });
  }

  /// Clears all game progress keys from legacy [SharedPreferences] while
  /// strictly preserving [protectedKeys] (`userAgeCategoryKey` and
  /// `userAgeCategoryVersionKey`).
  static Future<void> clearGameProgressPreservingAge(
    SharedPreferences prefs,
  ) async {
    final Set<String> keysToRemove = prefs
        .getKeys()
        .where((String key) => !protectedKeys.contains(key))
        .toSet();
    for (final String key in keysToRemove) {
      await prefs.remove(key);
    }
  }

  Future<void> _purgeKeys() async {
    await _store.remove(userAgeCategoryKey);
    await _store.remove(userAgeCategoryVersionKey);
  }

  Future<void> _rollback({
    required String? previousCategory,
    required String? previousVersion,
  }) async {
    try {
      final int? parsedPrevVersion = int.tryParse(previousVersion ?? '');
      if (isValidCategory(previousCategory) &&
          parsedPrevVersion == currentSchemaVersion) {
        await _store.setString(userAgeCategoryKey, previousCategory!);
        await _store.setString(userAgeCategoryVersionKey, previousVersion!);
      } else {
        await _purgeKeys();
      }
    } catch (rollbackError) {
      debugPrint('[AgeGate] Rollback failed: $rollbackError');
      try {
        await _store.remove(userAgeCategoryVersionKey);
      } catch (_) {}
    }
  }
}
