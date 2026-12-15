import 'package:flutter/foundation.dart';
import '../../../gameplay/domain/entities/grid_color.dart';
import '../../../gameplay/domain/entities/mind_grid_board.dart';
import 'campaign_foundation.dart';

/// Immutable domain entity representing a single campaign puzzle level.
@immutable
class PuzzleLevel {
  PuzzleLevel({
    required this.id,
    required this.chapterId,
    required this.levelNumber,
    required this.rows,
    required this.columns,
    required List<List<GridColor>> targetMatrix,
    required Set<GridColor> availableColors,
    required this.memorizeDuration,
    required this.goldTimeSeconds,
    required this.silverTimeSeconds,
  })  : targetMatrix = List.unmodifiable(
          targetMatrix.map((row) => List<GridColor>.unmodifiable(row)),
        ),
        availableColors = Set.unmodifiable(availableColors) {
    if (rows < 2 || rows > 6 || columns < 2 || columns > 6) {
      throw ArgumentError(
        'Grid dimensions must be between 2x2 and 6x6. Received: ${rows}x$columns.',
      );
    }
    if (levelNumber < 1 || levelNumber > 20) {
      throw ArgumentError(
        'Level number must be between 1 and 20. Received: $levelNumber.',
      );
    }
    final expectedId = 'c${chapterId.number}_l${levelNumber.toString().padLeft(2, '0')}';
    if (id != expectedId) {
      throw ArgumentError(
        'Level ID mismatch: expected "$expectedId" but received "$id".',
      );
    }
    if (this.targetMatrix.length != rows) {
      throw ArgumentError(
        'Target matrix rows count (${this.targetMatrix.length}) does not match declared rows ($rows).',
      );
    }
    for (int r = 0; r < rows; r++) {
      if (this.targetMatrix[r].length != columns) {
        throw ArgumentError(
          'Target matrix row $r length (${this.targetMatrix[r].length}) does not match declared columns ($columns).',
        );
      }
    }
    if (this.availableColors.isEmpty) {
      throw ArgumentError('Available colors set cannot be empty.');
    }
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < columns; c++) {
        final color = this.targetMatrix[r][c];
        if (!this.availableColors.contains(color)) {
          throw ArgumentError(
            'Matrix color ${color.name} at ($r, $c) is not present in availableColors.',
          );
        }
      }
    }
    if (memorizeDuration.inSeconds <= 0) {
      throw ArgumentError(
        'Memorize duration must be positive. Received: ${memorizeDuration.inSeconds}s.',
      );
    }
    if (goldTimeSeconds <= 0) {
      throw ArgumentError(
        'Gold time threshold must be positive. Received: $goldTimeSeconds.',
      );
    }
    if (silverTimeSeconds <= goldTimeSeconds) {
      throw ArgumentError(
        'Silver time threshold ($silverTimeSeconds) must be strictly greater than Gold time threshold ($goldTimeSeconds).',
      );
    }
  }

  /// Unique canonical level identifier (e.g., 'c1_l01' through 'c5_l20').
  final String id;

  /// Identifier of the chapter this level belongs to.
  final CampaignChapterId chapterId;

  /// Chapter-relative level number (1..20).
  final int levelNumber;

  /// Board row dimension (2..6).
  final int rows;

  /// Board column dimension (2..6).
  final int columns;

  /// Immutable 2D matrix of target solution colors.
  final List<List<GridColor>> targetMatrix;

  /// Set of selectable colors presented to the player in the palette.
  final Set<GridColor> availableColors;

  /// Duration allocated for the initial pattern memorization phase.
  final Duration memorizeDuration;

  /// Maximum elapsed reconstruction seconds to achieve 3 stars (Gold standard).
  final int goldTimeSeconds;

  /// Maximum elapsed reconstruction seconds to achieve at least 2 stars (Silver standard).
  final int silverTimeSeconds;

  /// Total number of cells on this board.
  int get totalCells => rows * columns;

  /// Memorize duration expressed in whole seconds.
  int get memorizeDurationSeconds => memorizeDuration.inSeconds;

  /// Convenience factory creating an active [MindGridBoard] configured with this level's targets.
  MindGridBoard createInitialBoard() => MindGridBoard.fromTargetMatrix(targetMatrix);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PuzzleLevel && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'PuzzleLevel(id: $id, ${rows}x$columns, colors: ${availableColors.length}, '
      'memorize: ${memorizeDurationSeconds}s, gold: ${goldTimeSeconds}s, silver: ${silverTimeSeconds}s)';
}
