/// Immutable coordinate representing a cell position on a MindGridBoard.
/// Pure Dart value object.
class GridPosition implements Comparable<GridPosition> {
  const GridPosition(this.row, this.col);

  final int row;
  final int col;

  /// Alias for [col] to support column-based naming.
  int get column => col;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GridPosition && other.row == row && other.col == col;
  }

  @override
  int get hashCode => Object.hash(row, col);

  @override
  int compareTo(GridPosition other) {
    final rowComp = row.compareTo(other.row);
    if (rowComp != 0) return rowComp;
    return col.compareTo(other.col);
  }

  @override
  String toString() => 'GridPosition($row, $col)';
}
