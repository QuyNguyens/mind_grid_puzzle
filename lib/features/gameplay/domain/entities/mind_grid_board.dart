import 'cell_status.dart';
import 'grid_cell.dart';
import 'grid_color.dart';
import 'grid_position.dart';

/// Immutable matrix of cells representing the MindGrid board.
/// Supports grid sizes from 2x2 through 6x6.
class MindGridBoard {
  MindGridBoard({
    required this.rows,
    required this.columns,
    required Map<GridPosition, GridCell> cells,
  }) : _cells = Map.unmodifiable(cells) {
    if (rows < 2 || rows > 6 || columns < 2 || columns > 6) {
      throw ArgumentError(
        'Grid dimensions must be between 2x2 and 6x6. Received: ${rows}x$columns.',
      );
    }
    if (_cells.length != rows * columns) {
      throw ArgumentError(
        'Expected ${rows * columns} cells, but received ${_cells.length}.',
      );
    }
  }

  final int rows;
  final int columns;
  final Map<GridPosition, GridCell> _cells;

  /// Unmodifiable view of all cells by position.
  Map<GridPosition, GridCell> get cells => _cells;

  int get totalCells => rows * columns;

  /// Retrieves cell at specified position. Throws if invalid coordinate.
  GridCell getCell(GridPosition pos) {
    final cell = _cells[pos];
    if (cell == null) {
      throw RangeError('GridPosition $pos is outside board dimensions (${rows}x$columns).');
    }
    return cell;
  }

  /// Retrieves cell at row and col indices.
  GridCell getCellAt(int row, int col) => getCell(GridPosition(row, col));

  /// Safe lookup returning null if out of bounds.
  GridCell? tryGetCell(GridPosition pos) => _cells[pos];

  /// Returns a new board with the updated cell.
  MindGridBoard withUpdatedCell(GridCell cell) {
    if (!_cells.containsKey(cell.position)) {
      throw ArgumentError('Cell position ${cell.position} does not exist on this board.');
    }
    final updated = Map<GridPosition, GridCell>.from(_cells);
    updated[cell.position] = cell;
    return MindGridBoard(
      rows: rows,
      columns: columns,
      cells: updated,
    );
  }

  /// True if all cells on the board have been locked as correct.
  bool get isAllLockedCorrect =>
      _cells.values.every((cell) => cell.status == CellStatus.lockedCorrect);

  /// Total count of cells currently locked as correct.
  int get lockedCount =>
      _cells.values.where((cell) => cell.status == CellStatus.lockedCorrect).length;

  /// Returns positions of all cells that are not yet locked correct.
  List<GridPosition> get unlockedPositions => _cells.values
      .where((cell) => cell.status != CellStatus.lockedCorrect)
      .map((c) => c.position)
      .toList();

  /// Returns positions of all cells that are completely empty (no player guess).
  List<GridPosition> get emptyPositions => _cells.values
      .where((cell) => cell.isEmpty)
      .map((c) => c.position)
      .toList();

  /// Creates a board from an ordered 2D list of target colors.
  factory MindGridBoard.fromTargetMatrix(List<List<GridColor>> matrix) {
    final r = matrix.length;
    final c = matrix.first.length;
    final map = <GridPosition, GridCell>{};

    for (int row = 0; row < r; row++) {
      if (matrix[row].length != c) {
        throw ArgumentError('Jagged matrix supplied; all rows must have identical length.');
      }
      for (int col = 0; col < c; col++) {
        final pos = GridPosition(row, col);
        map[pos] = GridCell(
          position: pos,
          targetColor: matrix[row][col],
        );
      }
    }

    return MindGridBoard(rows: r, columns: c, cells: map);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MindGridBoard) return false;
    if (other.rows != rows || other.columns != columns) return false;
    if (other._cells.length != _cells.length) return false;
    for (final entry in _cells.entries) {
      if (other._cells[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(rows, columns, Object.hashAll(_cells.values));
}
