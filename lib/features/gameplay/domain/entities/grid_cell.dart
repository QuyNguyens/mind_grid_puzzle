import 'cell_status.dart';
import 'grid_color.dart';
import 'grid_position.dart';

/// Immutable representation of a single cell in the MindGrid board.
class GridCell {
  const GridCell({
    required this.position,
    required this.targetColor,
    this.playerColor,
    this.status = CellStatus.empty,
  });

  /// The coordinate position on the board.
  final GridPosition position;

  /// The original target color that player must reconstruct.
  /// Pure domain invariant: NEVER mutated by user interaction.
  final GridColor targetColor;

  /// The color selected by the player, or null if unanswered.
  final GridColor? playerColor;

  /// Current validation status of this cell.
  final CellStatus status;

  /// Whether this cell has been verified correct and permanently locked.
  bool get isLocked => status == CellStatus.lockedCorrect;

  /// Whether the player's selected color matches the target.
  bool get isMatch => playerColor != null && playerColor == targetColor;

  /// Whether the cell has not yet received a player answer.
  bool get isEmpty => playerColor == null && status == CellStatus.empty;

  GridCell copyWith({
    GridPosition? position,
    GridColor? targetColor,
    GridColor? playerColor,
    bool clearPlayerColor = false,
    CellStatus? status,
  }) {
    return GridCell(
      position: position ?? this.position,
      targetColor: targetColor ?? this.targetColor,
      playerColor: clearPlayerColor ? null : (playerColor ?? this.playerColor),
      status: status ?? this.status,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GridCell &&
        other.position == position &&
        other.targetColor == targetColor &&
        other.playerColor == playerColor &&
        other.status == status;
  }

  @override
  int get hashCode => Object.hash(position, targetColor, playerColor, status);

  @override
  String toString() =>
      'GridCell(pos: $position, target: ${targetColor.name}, player: ${playerColor?.name}, status: ${status.name})';
}
