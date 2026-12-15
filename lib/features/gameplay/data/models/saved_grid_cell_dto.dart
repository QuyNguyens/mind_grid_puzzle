import '../../domain/entities/cell_status.dart';
import '../../domain/entities/grid_cell.dart';
import '../../domain/entities/grid_color.dart';
import '../../domain/entities/grid_position.dart';

/// DTO for serializing an individual grid cell.
class SavedGridCellDto {
  const SavedGridCellDto({
    required this.row,
    required this.col,
    required this.targetColorName,
    this.playerColorName,
    required this.statusName,
  });

  final int row;
  final int col;
  final String targetColorName;
  final String? playerColorName;
  final String statusName;

  factory SavedGridCellDto.fromEntity(GridCell cell) {
    return SavedGridCellDto(
      row: cell.position.row,
      col: cell.position.col,
      targetColorName: cell.targetColor.name,
      playerColorName: cell.playerColor?.name,
      statusName: cell.status.name,
    );
  }

  GridCell toEntity() {
    final targetColor = GridColor.values.firstWhere(
      (c) => c.name == targetColorName,
      orElse: () => GridColor.crimsonRed,
    );

    GridColor? playerColor;
    if (playerColorName != null) {
      playerColor = GridColor.values.firstWhere(
        (c) => c.name == playerColorName,
        orElse: () => targetColor,
      );
    }

    final status = CellStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => CellStatus.empty,
    );

    return GridCell(
      position: GridPosition(row, col),
      targetColor: targetColor,
      playerColor: playerColor,
      status: status,
    );
  }

  Map<String, dynamic> toJson() => {
        'row': row,
        'col': col,
        'target_color': targetColorName,
        'player_color': playerColorName,
        'status': statusName,
      };

  factory SavedGridCellDto.fromJson(Map<String, dynamic> json) {
    return SavedGridCellDto(
      row: json['row'] as int? ?? 0,
      col: json['col'] as int? ?? 0,
      targetColorName: json['target_color'] as String? ?? 'crimsonRed',
      playerColorName: json['player_color'] as String?,
      statusName: json['status'] as String? ?? 'empty',
    );
  }
}
