import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/puzzle_level.dart';

/// Centralized utility for formatting internal level identifiers and puzzle metadata
/// into clean, localized player-facing display titles.
///
/// Principles:
/// - Strictly decoupled from persistence, routing, and data models.
/// - Preserves internal canonical IDs ('c1_l14') everywhere in the engine.
/// - Strips technical prefixes ('c1_') and separators ('_l').
/// - Seamlessly supports both English ("Level 14") and Vietnamese ("Màn 14") via [AppLocalizations].
class LevelDisplayFormatter {
  const LevelDisplayFormatter._();

  /// Extracts the player-facing level number (1..20) from either a [PuzzleLevel]
  /// or a raw canonical level identifier string (e.g. 'c1_l14' -> 14, 'c2_l05' -> 5).
  ///
  /// Safely handles null, malformed strings, and fallback formats without throwing exceptions.
  static int? extractLevelNumber({PuzzleLevel? level, String? levelId}) {
    if (level != null) {
      return level.levelNumber;
    }
    if (levelId == null || levelId.isEmpty) {
      return null;
    }

    // Match standard canonical format: optional 'c{N}_' followed by 'l{N}' or 'L{N}'
    final match = RegExp(r'[Ll](\d+)').firstMatch(levelId);
    if (match != null) {
      final numStr = match.group(1);
      if (numStr != null) {
        return int.tryParse(numStr);
      }
    }

    // Fallback: match any continuous sequence of digits
    final fallbackMatch = RegExp(r'\d+').firstMatch(levelId);
    if (fallbackMatch != null) {
      return int.tryParse(fallbackMatch.group(0)!);
    }

    return null;
  }

  /// Returns the localized title for a level (e.g., "Level 14" in EN, "Màn 14" in VI).
  ///
  /// If the level number cannot be resolved, returns [fallback] (defaults to "Free Play").
  static String formatTitle({
    required AppLocalizations l10n,
    PuzzleLevel? level,
    String? levelId,
    String fallback = 'Free Play',
  }) {
    final number = extractLevelNumber(level: level, levelId: levelId);
    if (number != null) {
      return l10n.levelTitle(number);
    }
    return fallback;
  }

  /// Returns a localized level label with two-digit zero-padding (e.g., "Level 05" / "Màn 05").
  static String formatPaddedLevel({
    required bool isVi,
    required int levelNumber,
  }) {
    final padded = levelNumber.toString().padLeft(2, '0');
    return isVi ? 'Màn $padded' : 'Level $padded';
  }
}
