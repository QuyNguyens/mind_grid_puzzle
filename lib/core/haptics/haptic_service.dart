import 'package:flutter/services.dart';

/// Service wrapping Flutter's built-in HapticFeedback with safety guards.
class HapticService {
  const HapticService();

  /// Light impact for minor actions (e.g., cell selection, color tap).
  Future<void> lightImpact({required bool isEnabled}) async {
    if (!isEnabled) return;
    try {
      await HapticFeedback.lightImpact();
    } catch (_) {}
  }

  /// Medium impact for successful locks or pattern reveals.
  Future<void> mediumImpact({required bool isEnabled}) async {
    if (!isEnabled) return;
    try {
      await HapticFeedback.mediumImpact();
    } catch (_) {}
  }

  /// Heavy impact for mistakes and game over.
  Future<void> heavyImpact({required bool isEnabled}) async {
    if (!isEnabled) return;
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}
  }

  /// Subtle click for interface buttons.
  Future<void> selectionClick({required bool isEnabled}) async {
    if (!isEnabled) return;
    try {
      await HapticFeedback.selectionClick();
    } catch (_) {}
  }
}
