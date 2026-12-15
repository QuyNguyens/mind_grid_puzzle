import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import 'locale_notifier.dart';

/// Immutable state capturing sound and haptic preferences.
class SoundSettingsState {
  const SoundSettingsState({
    this.sfxEnabled = true,
    this.bgmEnabled = true,
    this.hapticsEnabled = true,
  });

  final bool sfxEnabled;
  final bool bgmEnabled;
  final bool hapticsEnabled;

  SoundSettingsState copyWith({
    bool? sfxEnabled,
    bool? bgmEnabled,
    bool? hapticsEnabled,
  }) {
    return SoundSettingsState(
      sfxEnabled: sfxEnabled ?? this.sfxEnabled,
      bgmEnabled: bgmEnabled ?? this.bgmEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SoundSettingsState &&
        other.sfxEnabled == sfxEnabled &&
        other.bgmEnabled == bgmEnabled &&
        other.hapticsEnabled == hapticsEnabled;
  }

  @override
  int get hashCode => Object.hash(sfxEnabled, bgmEnabled, hapticsEnabled);
}

/// Riverpod 3 Notifier managing sound and haptic preferences with local persistence.
class SoundSettingsNotifier extends Notifier<SoundSettingsState> {
  SharedPreferences? _getPrefs() {
    try {
      return ref.read(sharedPreferencesProvider);
    } catch (_) {
      return null;
    }
  }

  @override
  SoundSettingsState build() {
    final prefs = _getPrefs();
    final sfx = prefs?.getBool(AppConstants.keySfxEnabled) ?? true;
    final bgm = prefs?.getBool(AppConstants.keyBgmEnabled) ?? true;
    final haptics = prefs?.getBool(AppConstants.keyHapticsEnabled) ?? true;

    return SoundSettingsState(
      sfxEnabled: sfx,
      bgmEnabled: bgm,
      hapticsEnabled: haptics,
    );
  }

  /// Whether any audio playback (SFX or BGM) is currently enabled.
  bool get isSoundEnabled => state.sfxEnabled || state.bgmEnabled;

  /// Toggles master sound on or off, synchronizing both SFX and BGM states
  /// and persisting the preference to local storage.
  Future<void> toggleSound() async {
    final next = !isSoundEnabled;
    state = state.copyWith(sfxEnabled: next, bgmEnabled: next);
    try {
      final prefs = _getPrefs() ?? await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setBool(AppConstants.keySfxEnabled, next),
        prefs.setBool(AppConstants.keyBgmEnabled, next),
      ]);
    } catch (_) {}
  }

  Future<void> toggleSfx() => setSfx(!state.sfxEnabled);
  Future<void> toggleBgm() => setBgm(!state.bgmEnabled);
  Future<void> toggleHaptics() => setHaptics(!state.hapticsEnabled);

  Future<void> setSfx(bool enabled) async {
    state = state.copyWith(sfxEnabled: enabled);
    try {
      final prefs = _getPrefs() ?? await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.keySfxEnabled, enabled);
    } catch (_) {}
  }

  Future<void> setBgm(bool enabled) async {
    state = state.copyWith(bgmEnabled: enabled);
    try {
      final prefs = _getPrefs() ?? await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.keyBgmEnabled, enabled);
    } catch (_) {}
  }

  Future<void> setHaptics(bool enabled) async {
    state = state.copyWith(hapticsEnabled: enabled);
    try {
      final prefs = _getPrefs() ?? await SharedPreferences.getInstance();
      await prefs.setBool(AppConstants.keyHapticsEnabled, enabled);
    } catch (_) {}
  }
}

/// Provider exposing SoundSettingsState and its manager.
final soundSettingsProvider =
    NotifierProvider<SoundSettingsNotifier, SoundSettingsState>(
  SoundSettingsNotifier.new,
);
