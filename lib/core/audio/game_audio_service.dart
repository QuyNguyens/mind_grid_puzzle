import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/application/sound_settings_notifier.dart';
import '../haptics/haptic_service.dart';

/// Centralized audio and tactile feedback service for MindGrid.
/// Features dedicated SFX and BGM players, low-latency audio modes,
/// throttled sound effects, safe initialization, and synchronized user settings.
class GameAudioService {
  GameAudioService(this._ref, {HapticService? hapticService})
      : _hapticService = hapticService ?? const HapticService() {
    _init();
  }

  final Ref _ref;
  final HapticService _hapticService;

  late final AudioPlayer _sfxPlayer;
  late final AudioPlayer _bgmPlayer;

  final Map<String, DateTime> _lastPlayTime = {};
  static const Duration _sfxThrottleDuration = Duration(milliseconds: 60);

  bool _isDisposed = false;

  void _init() {
    _sfxPlayer = AudioPlayer();
    _bgmPlayer = AudioPlayer();

    _sfxPlayer.setPlayerMode(PlayerMode.lowLatency).catchError((_) {});
    _bgmPlayer.setReleaseMode(ReleaseMode.loop).catchError((_) {});

    // Listen to sound settings changes to immediately silence active audio if toggled off
    _ref.listen<SoundSettingsState>(soundSettingsProvider, (previous, next) {
      if (!next.sfxEnabled) {
        _sfxPlayer.stop().catchError((_) {});
      }
      if (!next.bgmEnabled) {
        _bgmPlayer.stop().catchError((_) {});
      }
    });
  }

  bool get isSfxEnabled {
    if (_isDisposed) return false;
    return _ref.read(soundSettingsProvider).sfxEnabled;
  }

  bool get isBgmEnabled {
    if (_isDisposed) return false;
    return _ref.read(soundSettingsProvider).bgmEnabled;
  }

  bool get isHapticsEnabled {
    if (_isDisposed) return false;
    return _ref.read(soundSettingsProvider).hapticsEnabled;
  }

  /// Plays a short sound effect with automatic throttling and safe error recovery.
  Future<void> playSfx(
    String assetPath, {
    bool checkThrottle = true,
  }) async {
    if (!isSfxEnabled || _isDisposed) return;

    if (checkThrottle) {
      final now = DateTime.now();
      final last = _lastPlayTime[assetPath];
      if (last != null && now.difference(last) < _sfxThrottleDuration) {
        return;
      }
      _lastPlayTime[assetPath] = now;
    }

    try {
      await _sfxPlayer.stop();
      if (!isSfxEnabled || _isDisposed) return;

      await _sfxPlayer.play(
        AssetSource(assetPath),
        mode: PlayerMode.lowLatency,
      );
    } catch (_) {
      // Audio playback errors are caught gracefully without interrupting gameplay
    }
  }

  /// Starts playing looping background music at the requested volume.
  Future<void> playBgm(
    String assetPath, {
    double volume = 0.5,
  }) async {
    if (!isBgmEnabled || _isDisposed) return;

    try {
      await _bgmPlayer.stop();
      if (!isBgmEnabled || _isDisposed) return;

      await _bgmPlayer.setVolume(volume);
      await _bgmPlayer.play(
        AssetSource(assetPath),
      );
    } catch (_) {}
  }

  /// Stops background music.
  Future<void> stopBgm() async {
    try {
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  /// Stops active sound effects.
  Future<void> stopSfx() async {
    try {
      await _sfxPlayer.stop();
    } catch (_) {}
  }

  /// Stops all active audio players immediately.
  Future<void> stopAll() async {
    try {
      await Future.wait([
        _sfxPlayer.stop(),
        _bgmPlayer.stop(),
      ]);
    } catch (_) {}
  }

  // Tactile / Haptic Triggers
  Future<void> triggerLightHaptic() =>
      _hapticService.lightImpact(isEnabled: isHapticsEnabled);

  Future<void> triggerMediumHaptic() =>
      _hapticService.mediumImpact(isEnabled: isHapticsEnabled);

  Future<void> triggerHeavyHaptic() =>
      _hapticService.heavyImpact(isEnabled: isHapticsEnabled);

  Future<void> triggerSelectionClick() =>
      _hapticService.selectionClick(isEnabled: isHapticsEnabled);

  /// Disposes audio player resources.
  void dispose() {
    _isDisposed = true;
    try {
      _sfxPlayer.dispose();
      _bgmPlayer.dispose();
    } catch (_) {}
  }
}

/// Provider exposing GameAudioService for the application.
final gameAudioServiceProvider = Provider<GameAudioService>((ref) {
  final service = GameAudioService(ref);
  ref.onDispose(() => service.dispose());
  return service;
});
