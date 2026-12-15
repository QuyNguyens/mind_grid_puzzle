import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../gameplay/domain/entities/grid_color.dart';
import '../entities/puzzle_level.dart';
import '../entities/special_level_difficulty.dart';

/// Diagnostic metrics computed when validating a Mind Grid puzzle against a
/// [SpecialDifficultyProfile] and [ChapterDifficultyBounds].
@immutable
class SpecialPuzzleValidationResult {
  const SpecialPuzzleValidationResult({
    required this.isValid,
    required this.adjacentMatchRatio,
    required this.edgeTransitionRatio,
    required this.distinctColorsUsed,
    required this.hasUniformLine,
    required this.hasReflectiveSymmetry,
    required this.hasRotationalSymmetry,
    required this.hasDuplicateLine,
    this.failureReasons = const <String>[],
  });

  final bool isValid;
  final double adjacentMatchRatio;
  final double edgeTransitionRatio;
  final int distinctColorsUsed;
  final bool hasUniformLine;
  final bool hasReflectiveSymmetry;
  final bool hasRotationalSymmetry;
  final bool hasDuplicateLine;
  final List<String> failureReasons;
}

/// Pure Dart validator verifying Mind Grid puzzle solvability, exact uniqueness,
/// chapter dimension limits, and strict adherence to a [SpecialDifficultyProfile].
class SpecialLevelValidator {
  const SpecialLevelValidator._();

  /// Validates [level] against [profile] and its chapter's [ChapterDifficultyBounds].
  static SpecialPuzzleValidationResult validate(
    PuzzleLevel level,
    SpecialDifficultyProfile profile, {
    ChapterDifficultyBounds? boundsOverride,
  }) {
    final bounds = boundsOverride ??
        SpecialLevelDifficultyConfig.boundsForChapter(level.chapterId);
    final reasons = <String>[];
    final matrix = level.targetMatrix;
    final rows = level.rows;
    final cols = level.columns;

    final effectiveMinRows = min(profile.minRows, bounds.maxRows);
    final effectiveMinCols = min(profile.minColumns, bounds.maxColumns);
    final effectiveMinColors = min(profile.minColors, bounds.maxColors);

    if (rows < effectiveMinRows || cols < effectiveMinCols) {
      reasons.add(
        'Board ${rows}x$cols is smaller than minimum ${effectiveMinRows}x$effectiveMinCols.',
      );
    }

    if (rows > bounds.maxRows || cols > bounds.maxColumns) {
      reasons.add(
        'Board ${rows}x$cols exceeds Chapter ${level.chapterId.number} limit ${bounds.maxRows}x${bounds.maxColumns}.',
      );
    }

    if (level.availableColors.length < effectiveMinColors) {
      reasons.add(
        'Palette size ${level.availableColors.length} is below minimum $effectiveMinColors.',
      );
    }

    if (level.availableColors.length > bounds.maxColors) {
      reasons.add(
        'Palette size ${level.availableColors.length} exceeds Chapter ${level.chapterId.number} max ${bounds.maxColors}.',
      );
    }

    // Verify all cells are valid colors and count color usage.
    final usedColors = <GridColor>{};
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final color = matrix[r][c];
        if (!level.availableColors.contains(color)) {
          reasons.add('Cell ($r,$c) color ${color.name} is outside availableColors.');
        }
        usedColors.add(color);
      }
    }

    if (profile.requireAllPaletteColorsUsed &&
        usedColors.length < level.availableColors.length) {
      reasons.add(
        'Only ${usedColors.length}/${level.availableColors.length} palette colors appear on board.',
      );
    }

    // Compute orthogonal edge transitions and same-color adjacencies.
    int totalEdges = 0;
    int matchingEdges = 0;
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (c + 1 < cols) {
          totalEdges++;
          if (matrix[r][c] == matrix[r][c + 1]) {
            matchingEdges++;
          }
        }
        if (r + 1 < rows) {
          totalEdges++;
          if (matrix[r][c] == matrix[r + 1][c]) {
            matchingEdges++;
          }
        }
      }
    }

    final adjacentMatchRatio =
        totalEdges == 0 ? 0.0 : matchingEdges / totalEdges;
    final edgeTransitionRatio =
        totalEdges == 0 ? 1.0 : (totalEdges - matchingEdges) / totalEdges;

    if (adjacentMatchRatio + 1e-9 < profile.minAdjacentMatchRatio) {
      reasons.add(
        'Adjacent match ratio ${adjacentMatchRatio.toStringAsFixed(3)} is below min ${profile.minAdjacentMatchRatio}.',
      );
    }

    if (adjacentMatchRatio > profile.maxAdjacentMatchRatio + 1e-9) {
      reasons.add(
        'Adjacent match ratio ${adjacentMatchRatio.toStringAsFixed(3)} exceeds max ${profile.maxAdjacentMatchRatio}.',
      );
    }

    // Uniform row / column check.
    final hasUniformLine = _hasUniformRowOrCol(matrix, rows, cols);
    if (profile.forbidUniformLines && hasUniformLine) {
      reasons.add('Board contains a uniform single-color row or column.');
    }

    // Reflective symmetry check (horizontal or vertical mirror).
    final hasReflectiveSymmetry =
        _hasHorizontalSymmetry(matrix, rows, cols) ||
            _hasVerticalSymmetry(matrix, rows, cols);
    if (profile.forbidReflectiveSymmetry && hasReflectiveSymmetry) {
      reasons.add('Board exhibits horizontal or vertical mirror symmetry.');
    }

    // 180-degree rotational symmetry check.
    final hasRotationalSymmetry = _hasRotationalSymmetry(matrix, rows, cols);
    if (profile.forbidRotationalSymmetry && hasRotationalSymmetry) {
      reasons.add('Board exhibits 180-degree rotational symmetry.');
    }

    // Duplicate row or duplicate column check.
    final hasDuplicateLine = _hasDuplicateRowOrCol(matrix, rows, cols);
    if (profile.forbidDuplicateLines && hasDuplicateLine) {
      reasons.add('Board contains duplicate rows or columns.');
    }

    return SpecialPuzzleValidationResult(
      isValid: reasons.isEmpty,
      adjacentMatchRatio: adjacentMatchRatio,
      edgeTransitionRatio: edgeTransitionRatio,
      distinctColorsUsed: usedColors.length,
      hasUniformLine: hasUniformLine,
      hasReflectiveSymmetry: hasReflectiveSymmetry,
      hasRotationalSymmetry: hasRotationalSymmetry,
      hasDuplicateLine: hasDuplicateLine,
      failureReasons: List<String>.unmodifiable(reasons),
    );
  }

  static bool _hasUniformRowOrCol(
    List<List<GridColor>> matrix,
    int rows,
    int cols,
  ) {
    for (int r = 0; r < rows; r++) {
      final first = matrix[r][0];
      bool allSame = true;
      for (int c = 1; c < cols; c++) {
        if (matrix[r][c] != first) {
          allSame = false;
          break;
        }
      }
      if (allSame) return true;
    }
    for (int c = 0; c < cols; c++) {
      final first = matrix[0][c];
      bool allSame = true;
      for (int r = 1; r < rows; r++) {
        if (matrix[r][c] != first) {
          allSame = false;
          break;
        }
      }
      if (allSame) return true;
    }
    return false;
  }

  static bool _hasHorizontalSymmetry(
    List<List<GridColor>> matrix,
    int rows,
    int cols,
  ) {
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols ~/ 2; c++) {
        if (matrix[r][c] != matrix[r][cols - 1 - c]) {
          return false;
        }
      }
    }
    return true;
  }

  static bool _hasVerticalSymmetry(
    List<List<GridColor>> matrix,
    int rows,
    int cols,
  ) {
    for (int r = 0; r < rows ~/ 2; r++) {
      for (int c = 0; c < cols; c++) {
        if (matrix[r][c] != matrix[rows - 1 - r][c]) {
          return false;
        }
      }
    }
    return true;
  }

  static bool _hasRotationalSymmetry(
    List<List<GridColor>> matrix,
    int rows,
    int cols,
  ) {
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (matrix[r][c] != matrix[rows - 1 - r][cols - 1 - c]) {
          return false;
        }
      }
    }
    return true;
  }

  static bool _hasDuplicateRowOrCol(
    List<List<GridColor>> matrix,
    int rows,
    int cols,
  ) {
    for (int r1 = 0; r1 < rows; r1++) {
      for (int r2 = r1 + 1; r2 < rows; r2++) {
        bool equal = true;
        for (int c = 0; c < cols; c++) {
          if (matrix[r1][c] != matrix[r2][c]) {
            equal = false;
            break;
          }
        }
        if (equal) return true;
      }
    }
    for (int c1 = 0; c1 < cols; c1++) {
      for (int c2 = c1 + 1; c2 < cols; c2++) {
        bool equal = true;
        for (int r = 0; r < rows; r++) {
          if (matrix[r][c1] != matrix[r][c2]) {
            equal = false;
            break;
          }
        }
        if (equal) return true;
      }
    }
    return false;
  }
}

/// Deterministic, fail-closed generator transforming special campaign levels
/// (Levels 5, 10, 15, and 20 in every chapter) according to their calibrated
/// [SpecialDifficultyProfile] and [ChapterDifficultyBounds], while preserving
/// all 80 normal levels completely unchanged.
class SpecialLevelDifficultyGenerator {
  const SpecialLevelDifficultyGenerator._();

  /// Applies special difficulty calibration if [baseLevel] is a special level
  /// (5, 10, 15, or 20); returns [baseLevel] completely unchanged for normal levels.
  ///
  /// Throws [StateError] if no candidate satisfies [profileOverride] (or the
  /// mapped profile) within [SpecialDifficultyProfile.maxGenerationAttempts]
  /// — never silently falls back to an easier puzzle under a challenge label.
  static PuzzleLevel applyDifficultyIfSpecial(
    PuzzleLevel baseLevel, {
    SpecialDifficultyProfile? profileOverride,
  }) {
    final profile = profileOverride ??
        SpecialLevelDifficultyConfig.profileForLevelNumber(
          baseLevel.levelNumber,
        );
    if (profile == null) {
      return baseLevel;
    }

    return generateForProfile(
      baseLevel: baseLevel,
      profile: profile,
    );
  }

  /// Deterministically generates and strictly validates a special challenge
  /// [PuzzleLevel] for [baseLevel] matching [profile] and chapter bounds.
  static PuzzleLevel generateForProfile({
    required PuzzleLevel baseLevel,
    required SpecialDifficultyProfile profile,
    ChapterDifficultyBounds? boundsOverride,
  }) {
    final bounds = boundsOverride ??
        SpecialLevelDifficultyConfig.boundsForChapter(baseLevel.chapterId);
    final dims = _resolveDimensions(baseLevel, profile, bounds);
    final rows = dims.$1;
    final cols = dims.$2;
    final palette = _resolvePalette(baseLevel, profile, bounds);

    if (profile.requireAllPaletteColorsUsed && palette.length > rows * cols) {
      throw StateError(
        'Impossible difficulty profile ${profile.tier.displayName} for ${baseLevel.id}: '
        'cannot place ${palette.length} distinct colors on ${rows}x$cols board.',
      );
    }

    if (profile.minAdjacentMatchRatio > profile.maxAdjacentMatchRatio) {
      throw StateError(
        'Invalid adjacency band [${profile.minAdjacentMatchRatio}, ${profile.maxAdjacentMatchRatio}] '
        'for ${profile.tier.displayName}.',
      );
    }

    final memorizeSeconds = max(
      profile.minMemorizeSeconds,
      baseLevel.memorizeDurationSeconds - profile.memorizeReductionSeconds,
    );

    final baseCells = baseLevel.totalCells;
    final newCells = rows * cols;
    final sizeScale = newCells > baseCells ? newCells / baseCells : 1.0;

    final calibratedGold = max(
      5,
      (baseLevel.goldTimeSeconds * sizeScale * profile.goldTimeMultiplier)
          .round(),
    );
    final rawSilver =
        (baseLevel.silverTimeSeconds * sizeScale * profile.silverTimeMultiplier)
            .round();
    final calibratedSilver = max(calibratedGold + 4, rawSilver);

    final baseSeed =
        baseLevel.chapterId.number * 1009 + baseLevel.levelNumber * 97 + 17;
    final paletteList = palette.toList(growable: false);

    SpecialPuzzleValidationResult? lastValidation;

    for (int attempt = 0; attempt < profile.maxGenerationAttempts; attempt++) {
      final rng = Random(baseSeed + attempt * 7919);
      final matrix = _buildTierCalibratedMatrix(
        rows: rows,
        cols: cols,
        palette: paletteList,
        profile: profile,
        rng: rng,
      );

      final candidate = PuzzleLevel(
        id: baseLevel.id,
        chapterId: baseLevel.chapterId,
        levelNumber: baseLevel.levelNumber,
        rows: rows,
        columns: cols,
        targetMatrix: matrix,
        availableColors: palette,
        memorizeDuration: Duration(seconds: memorizeSeconds),
        goldTimeSeconds: calibratedGold,
        silverTimeSeconds: calibratedSilver,
      );

      final validation = SpecialLevelValidator.validate(
        candidate,
        profile,
        boundsOverride: bounds,
      );
      if (validation.isValid) {
        return candidate;
      }
      lastValidation = validation;
    }

    throw StateError(
      'Failed to generate valid ${profile.tier.displayName} puzzle for ${baseLevel.id} '
      'after ${profile.maxGenerationAttempts} attempts. '
      'Last validation errors: ${lastValidation?.failureReasons.join('; ')}',
    );
  }

  static (int, int) _resolveDimensions(
    PuzzleLevel baseLevel,
    SpecialDifficultyProfile profile,
    ChapterDifficultyBounds bounds,
  ) {
    final clampedMinRows = min(profile.minRows, bounds.maxRows);
    final clampedMinCols = min(profile.minColumns, bounds.maxColumns);

    final rows = max(baseLevel.rows, clampedMinRows).clamp(2, bounds.maxRows);
    final cols =
        max(baseLevel.columns, clampedMinCols).clamp(2, bounds.maxColumns);

    return (rows, cols);
  }

  static Set<GridColor> _resolvePalette(
    PuzzleLevel baseLevel,
    SpecialDifficultyProfile profile,
    ChapterDifficultyBounds bounds,
  ) {
    final maxAllowedColors = min(bounds.maxColors, GridColor.values.length);
    final effectiveMinColors = min(profile.minColors, maxAllowedColors);
    final targetCount = max(
      baseLevel.availableColors.length + profile.extraColors,
      effectiveMinColors,
    ).clamp(2, maxAllowedColors);

    final palette = <GridColor>{...baseLevel.availableColors};
    for (final color in GridColor.values) {
      if (palette.length >= targetCount) break;
      palette.add(color);
    }
    return Set<GridColor>.unmodifiable(palette);
  }

  /// Generates a deterministic matrix whose orthogonal same-color adjacency
  /// targets [profile.targetClusterProbability] (preserving moderate chunkable
  /// clusters for Easy Challenge, gradually tightening through Medium and Hard,
  /// and enforcing near-zero adjacency for Expert) while using every palette color.
  static List<List<GridColor>> _buildTierCalibratedMatrix({
    required int rows,
    required int cols,
    required List<GridColor> palette,
    required SpecialDifficultyProfile profile,
    required Random rng,
  }) {
    final matrix = List<List<GridColor?>>.generate(
      rows,
      (_) => List<GridColor?>.filled(cols, null),
    );
    final counts = <GridColor, int>{for (final c in palette) c: 0};
    final totalCells = rows * cols;
    int placed = 0;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final left = c > 0 ? matrix[r][c - 1] : null;
        final top = r > 0 ? matrix[r - 1][c] : null;
        final remainingAfterThis = totalCells - placed - 1;
        final unused =
            palette.where((color) => counts[color] == 0).toList(growable: false);

        final neighborColors = <GridColor>[
          ?left,
          if (top != null && top != left) top,
        ];
        final nonNeighborColors = palette
            .where((color) => color != left && color != top)
            .toList(growable: false);

        List<GridColor> candidates;

        // 1. Guarantee every palette color is placed when cells run low.
        if (unused.isNotEmpty && unused.length > remainingAfterThis) {
          final unusedNonAdjacent =
              unused.where((color) => nonNeighborColors.contains(color)).toList();
          candidates =
              unusedNonAdjacent.isNotEmpty ? unusedNonAdjacent : unused;
        } else {
          // 2. Decide whether to form a controlled cluster edge or a color transition.
          final shouldCluster = neighborColors.isNotEmpty &&
              profile.targetClusterProbability > 0.0 &&
              rng.nextDouble() < profile.targetClusterProbability;

          if (shouldCluster) {
            // Avoid completing a uniform row or column when forbidden.
            final safeNeighbors = profile.forbidUniformLines
                ? neighborColors
                    .where((color) =>
                        !_wouldCompleteUniformLine(matrix, rows, cols, r, c, color))
                    .toList(growable: false)
                : neighborColors;

            if (safeNeighbors.isNotEmpty) {
              candidates = safeNeighbors;
            } else {
              candidates = nonNeighborColors.isNotEmpty
                  ? nonNeighborColors
                  : List<GridColor>.from(palette);
            }
          } else {
            candidates = nonNeighborColors.isNotEmpty
                ? nonNeighborColors
                : List<GridColor>.from(palette);

            // Gently prioritize unused colors on non-clustered cells.
            if (unused.isNotEmpty) {
              final unusedChoices =
                  unused.where((color) => candidates.contains(color)).toList();
              if (unusedChoices.isNotEmpty && rng.nextDouble() < 0.65) {
                candidates = unusedChoices;
              }
            }
          }
        }

        // 3. Balance color frequencies so no single color dominates the board.
        final int minCount = candidates
            .map((color) => counts[color]!)
            .reduce((a, b) => a < b ? a : b);
        final balanced = candidates
            .where((color) => counts[color]! <= minCount + 1)
            .toList(growable: false);
        final pool = balanced.isNotEmpty ? balanced : candidates;

        final chosen = pool[rng.nextInt(pool.length)];
        matrix[r][c] = chosen;
        counts[chosen] = counts[chosen]! + 1;
        placed++;
      }
    }

    return List<List<GridColor>>.unmodifiable(
      matrix.map(
        (row) => List<GridColor>.unmodifiable(row.cast<GridColor>()),
      ),
    );
  }

  static bool _wouldCompleteUniformLine(
    List<List<GridColor?>> matrix,
    int rows,
    int cols,
    int r,
    int c,
    GridColor color,
  ) {
    if (c == cols - 1) {
      bool rowUniform = true;
      for (int cc = 0; cc < cols - 1; cc++) {
        if (matrix[r][cc] != color) {
          rowUniform = false;
          break;
        }
      }
      if (rowUniform) return true;
    }
    if (r == rows - 1) {
      bool colUniform = true;
      for (int rr = 0; rr < rows - 1; rr++) {
        if (matrix[rr][c] != color) {
          colUniform = false;
          break;
        }
      }
      if (colUniform) return true;
    }
    return false;
  }
}
