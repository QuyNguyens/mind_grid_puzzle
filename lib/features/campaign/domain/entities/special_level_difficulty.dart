import 'package:flutter/foundation.dart';

import 'campaign_foundation.dart';

/// Centralized difficulty tier classification for Mind Grid campaign levels.
///
/// Maps special milestone levels in every chapter to escalating difficulty tiers:
/// - Level 5:  [easyChallenge]   (Cyan / Teal)
/// - Level 10: [mediumChallenge] (Amber / Gold)
/// - Level 15: [hardChallenge]   (Orange)
/// - Level 20: [expertChallenge] (Red / Crimson)
/// - All other levels: [normal]
enum SpecialLevelDifficulty {
  normal,
  easyChallenge,
  mediumChallenge,
  hardChallenge,
  expertChallenge;

  /// Whether this tier represents one of the four special challenge milestones.
  bool get isSpecial => this != SpecialLevelDifficulty.normal;

  /// Human-readable English tier name.
  String get displayName {
    switch (this) {
      case SpecialLevelDifficulty.normal:
        return 'Standard';
      case SpecialLevelDifficulty.easyChallenge:
        return 'Easy Challenge';
      case SpecialLevelDifficulty.mediumChallenge:
        return 'Medium Challenge';
      case SpecialLevelDifficulty.hardChallenge:
        return 'Hard Challenge';
      case SpecialLevelDifficulty.expertChallenge:
        return 'Expert Challenge';
    }
  }
}

/// Chapter-specific ceiling ensuring special challenge levels respect each
/// chapter's foundational grid-size and palette progression identity.
@immutable
class ChapterDifficultyBounds {
  const ChapterDifficultyBounds({
    required this.chapterId,
    required this.maxRows,
    required this.maxColumns,
    required this.maxColors,
  });

  final CampaignChapterId chapterId;
  final int maxRows;
  final int maxColumns;
  final int maxColors;
}

/// Immutable difficulty parameter profile applied to a Mind Grid special level.
///
/// Uses exclusively Mind Grid's existing puzzle mechanics (grid dimensions within
/// chapter bounds, active palette size, controlled spatial adjacency/cluster bands,
/// symmetry elimination, memorization duration, and Gold/Silver star thresholds).
@immutable
class SpecialDifficultyProfile {
  const SpecialDifficultyProfile({
    required this.tier,
    required this.minRows,
    required this.minColumns,
    required this.extraColors,
    required this.minColors,
    required this.memorizeReductionSeconds,
    required this.minMemorizeSeconds,
    required this.minAdjacentMatchRatio,
    required this.maxAdjacentMatchRatio,
    required this.targetClusterProbability,
    required this.forbidUniformLines,
    required this.forbidReflectiveSymmetry,
    required this.forbidRotationalSymmetry,
    required this.forbidDuplicateLines,
    required this.requireAllPaletteColorsUsed,
    required this.goldTimeMultiplier,
    required this.silverTimeMultiplier,
    this.maxGenerationAttempts = 256,
  });

  final SpecialLevelDifficulty tier;

  /// Desired minimum board dimensions (clamped by [ChapterDifficultyBounds]).
  final int minRows;
  final int minColumns;

  /// Additional distinct colors added on top of the base level's palette
  /// (clamped by [ChapterDifficultyBounds.maxColors] and 7 total colors).
  final int extraColors;

  /// Desired minimum colors active in the palette (clamped by chapter max).
  final int minColors;

  /// Seconds shaved off base memorization window (bounded below by [minMemorizeSeconds]).
  final int memorizeReductionSeconds;

  /// Minimum safe memorization window in seconds to ensure human solvability.
  final int minMemorizeSeconds;

  /// Lower bound on orthogonally adjacent cells sharing the same color
  /// (`adjacentMatchingEdges / totalOrthogonalEdges`).
  /// Ensures easier challenge tiers preserve accessible visual chunking rather
  /// than collapsing immediately to 0% Expert-level entropy.
  final double minAdjacentMatchRatio;

  /// Upper bound on orthogonally adjacent cells sharing the same color.
  /// Strictly decreases from Easy (5) -> Medium (10) -> Hard (15) -> Expert (20).
  final double maxAdjacentMatchRatio;

  /// Generator guidance probability targeting the midpoint of
  /// `[minAdjacentMatchRatio, maxAdjacentMatchRatio]`.
  final double targetClusterProbability;

  /// Disallows any row or column filled with a single uniform color.
  final bool forbidUniformLines;

  /// Disallows full horizontal or vertical mirror symmetry.
  final bool forbidReflectiveSymmetry;

  /// Disallows 180-degree rotational symmetry.
  final bool forbidRotationalSymmetry;

  /// Disallows identical duplicate rows or duplicate columns.
  final bool forbidDuplicateLines;

  /// Requires every color in `availableColors` to appear at least once on the board.
  final bool requireAllPaletteColorsUsed;

  /// Multiplier tightening Gold (3-star) time threshold relative to base calibration.
  final double goldTimeMultiplier;

  /// Multiplier tightening Silver (2-star) time threshold relative to base calibration.
  final double silverTimeMultiplier;

  /// Hard retry cap during deterministic generation to bound CPU work on low-end devices.
  final int maxGenerationAttempts;

  /// Derived minimum orthogonal color transition ratio (`1 - maxAdjacentMatchRatio`).
  double get minEdgeTransitionRatio => 1.0 - maxAdjacentMatchRatio;

  /// Derived maximum orthogonal color transition ratio (`1 - minAdjacentMatchRatio`).
  double get maxEdgeTransitionRatio => 1.0 - minAdjacentMatchRatio;
}

/// Centralized lookup mapping chapters and special level numbers (5, 10, 15, 20)
/// to their [ChapterDifficultyBounds], [SpecialLevelDifficulty], and
/// [SpecialDifficultyProfile].
class SpecialLevelDifficultyConfig {
  const SpecialLevelDifficultyConfig._();

  static const Set<int> specialLevelNumbers = <int>{5, 10, 15, 20};

  /// Chapter-aware dimension and palette ceilings preserving each chapter's identity:
  /// - Chapter 1: Foundational 2×2 & 3×3 grids (never expands to 3×4 or 4×4)
  /// - Chapter 2: 3×3 & 4×4 patterns (capped at 4×4)
  /// - Chapter 3: Dense 4×4 grids (capped at 4×4)
  /// - Chapter 4: 4×4 & 5×5 grids (capped at 5×5)
  /// - Chapter 5: Apex 5×5 & 6×6 grids (capped at 6×6)
  static ChapterDifficultyBounds boundsForChapter(CampaignChapterId chapterId) {
    switch (chapterId) {
      case CampaignChapterId.chapter1:
        return const ChapterDifficultyBounds(
          chapterId: CampaignChapterId.chapter1,
          maxRows: 3,
          maxColumns: 3,
          maxColors: 4,
        );
      case CampaignChapterId.chapter2:
        return const ChapterDifficultyBounds(
          chapterId: CampaignChapterId.chapter2,
          maxRows: 4,
          maxColumns: 4,
          maxColors: 5,
        );
      case CampaignChapterId.chapter3:
        return const ChapterDifficultyBounds(
          chapterId: CampaignChapterId.chapter3,
          maxRows: 4,
          maxColumns: 4,
          maxColors: 6,
        );
      case CampaignChapterId.chapter4:
        return const ChapterDifficultyBounds(
          chapterId: CampaignChapterId.chapter4,
          maxRows: 5,
          maxColumns: 5,
          maxColors: 7,
        );
      case CampaignChapterId.chapter5:
        return const ChapterDifficultyBounds(
          chapterId: CampaignChapterId.chapter5,
          maxRows: 6,
          maxColumns: 6,
          maxColors: 7,
        );
    }
  }

  /// Returns the [SpecialLevelDifficulty] assigned to [levelNumber] (1..20).
  static SpecialLevelDifficulty tierForLevelNumber(int levelNumber) {
    switch (levelNumber) {
      case 5:
        return SpecialLevelDifficulty.easyChallenge;
      case 10:
        return SpecialLevelDifficulty.mediumChallenge;
      case 15:
        return SpecialLevelDifficulty.hardChallenge;
      case 20:
        return SpecialLevelDifficulty.expertChallenge;
      default:
        return SpecialLevelDifficulty.normal;
    }
  }

  /// Returns `true` if [levelNumber] is a special challenge level (5, 10, 15, or 20).
  static bool isSpecialLevelNumber(int levelNumber) =>
      specialLevelNumbers.contains(levelNumber);

  /// Profile for Level 5 — Easy Challenge (Cyan / Teal).
  /// Preserves moderate same-color clustering (22%–38%) for accessible chunking
  /// while adding palette variety and banning uniform single-color lines.
  static const SpecialDifficultyProfile easyChallengeProfile =
      SpecialDifficultyProfile(
    tier: SpecialLevelDifficulty.easyChallenge,
    minRows: 2,
    minColumns: 3,
    extraColors: 1,
    minColors: 3,
    memorizeReductionSeconds: 1,
    minMemorizeSeconds: 3,
    minAdjacentMatchRatio: 0.22,
    maxAdjacentMatchRatio: 0.38,
    targetClusterProbability: 0.55,
    forbidUniformLines: true,
    forbidReflectiveSymmetry: false,
    forbidRotationalSymmetry: false,
    forbidDuplicateLines: false,
    requireAllPaletteColorsUsed: true,
    goldTimeMultiplier: 0.95,
    silverTimeMultiplier: 0.97,
  );

  /// Profile for Level 10 — Medium Challenge (Amber / Gold).
  /// Tightens clustering (12%–21%), breaks mirror symmetry shortcuts,
  /// and increases interconnected color transitions across the board.
  static const SpecialDifficultyProfile mediumChallengeProfile =
      SpecialDifficultyProfile(
    tier: SpecialLevelDifficulty.mediumChallenge,
    minRows: 3,
    minColumns: 3,
    extraColors: 1,
    minColors: 4,
    memorizeReductionSeconds: 1,
    minMemorizeSeconds: 3,
    minAdjacentMatchRatio: 0.12,
    maxAdjacentMatchRatio: 0.21,
    targetClusterProbability: 0.30,
    forbidUniformLines: true,
    forbidReflectiveSymmetry: true,
    forbidRotationalSymmetry: false,
    forbidDuplicateLines: false,
    requireAllPaletteColorsUsed: true,
    goldTimeMultiplier: 0.90,
    silverTimeMultiplier: 0.94,
  );

  /// Profile for Level 15 — Hard Challenge (Orange).
  /// Enforces sparse adjacency (5%–11%), eliminates both reflective and 180°
  /// rotational symmetry, and tightens recall timing thresholds.
  static const SpecialDifficultyProfile hardChallengeProfile =
      SpecialDifficultyProfile(
    tier: SpecialLevelDifficulty.hardChallenge,
    minRows: 3,
    minColumns: 3,
    extraColors: 1,
    minColors: 4,
    memorizeReductionSeconds: 1,
    minMemorizeSeconds: 3,
    minAdjacentMatchRatio: 0.05,
    maxAdjacentMatchRatio: 0.11,
    targetClusterProbability: 0.15,
    forbidUniformLines: true,
    forbidReflectiveSymmetry: true,
    forbidRotationalSymmetry: true,
    forbidDuplicateLines: false,
    requireAllPaletteColorsUsed: true,
    goldTimeMultiplier: 0.85,
    silverTimeMultiplier: 0.90,
  );

  /// Profile for Level 20 — Expert Challenge (Red / Crimson).
  /// Highest structural complexity within chapter bounds: near-zero/zero same-color
  /// adjacency (0%–4%), zero reflective/rotational symmetry, zero duplicate rows/cols,
  /// richer chapter-bounded palette, and tightest memorization/star thresholds.
  static const SpecialDifficultyProfile expertChallengeProfile =
      SpecialDifficultyProfile(
    tier: SpecialLevelDifficulty.expertChallenge,
    minRows: 3,
    minColumns: 3,
    extraColors: 2,
    minColors: 4,
    memorizeReductionSeconds: 2,
    minMemorizeSeconds: 3,
    minAdjacentMatchRatio: 0.0,
    maxAdjacentMatchRatio: 0.04,
    targetClusterProbability: 0.0,
    forbidUniformLines: true,
    forbidReflectiveSymmetry: true,
    forbidRotationalSymmetry: true,
    forbidDuplicateLines: true,
    requireAllPaletteColorsUsed: true,
    goldTimeMultiplier: 0.80,
    silverTimeMultiplier: 0.85,
  );

  /// Resolves the [SpecialDifficultyProfile] for [levelNumber], or `null` for normal levels.
  static SpecialDifficultyProfile? profileForLevelNumber(int levelNumber) {
    switch (tierForLevelNumber(levelNumber)) {
      case SpecialLevelDifficulty.easyChallenge:
        return easyChallengeProfile;
      case SpecialLevelDifficulty.mediumChallenge:
        return mediumChallengeProfile;
      case SpecialLevelDifficulty.hardChallenge:
        return hardChallengeProfile;
      case SpecialLevelDifficulty.expertChallenge:
        return expertChallengeProfile;
      case SpecialLevelDifficulty.normal:
        return null;
    }
  }
}
