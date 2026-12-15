import '../../domain/entities/game_phase.dart';
import '../../domain/entities/grid_cell.dart';
import '../../domain/entities/grid_color.dart';
import '../../domain/entities/grid_position.dart';
import '../../domain/entities/memory_session.dart';
import '../../domain/entities/mind_grid_board.dart';
import 'saved_grid_cell_dto.dart';

/// DTO for serializing and safely recovering active gameplay sessions.
class SavedSessionDto {
  const SavedSessionDto({
    this.version = currentVersion,
    required this.sessionId,
    this.levelId,
    required this.rows,
    required this.columns,
    required this.cells,
    required this.activePalette,
    required this.phaseName,
    this.previousPhaseBeforePauseName,
    this.selectedRow,
    this.selectedCol,
    required this.mistakesCount,
    required this.maxMistakes,
    required this.hintsUsed,
    required this.hasUsedReplay,
    required this.memorizeDurationSeconds,
    required this.memorizeRemainingSeconds,
    required this.replayRemainingSeconds,
    required this.elapsedSeconds,
    this.goldTimeSeconds = 15,
    this.silverTimeSeconds = 30,
    required this.updatedAtIso,
  });

  static const int currentVersion = 1;

  final int version;
  final String sessionId;
  final String? levelId;
  final int rows;
  final int columns;
  final List<SavedGridCellDto> cells;
  final List<String> activePalette;
  final String phaseName;
  final String? previousPhaseBeforePauseName;
  final int? selectedRow;
  final int? selectedCol;
  final int mistakesCount;
  final int maxMistakes;
  final int hintsUsed;
  final bool hasUsedReplay;
  final int memorizeDurationSeconds;
  final int memorizeRemainingSeconds;
  final int replayRemainingSeconds;
  final int elapsedSeconds;
  final int goldTimeSeconds;
  final int silverTimeSeconds;
  final String updatedAtIso;

  factory SavedSessionDto.fromEntity(MemorySession session) {
    final cellDtos = session.board.cells.values
        .map((cell) => SavedGridCellDto.fromEntity(cell))
        .toList();

    return SavedSessionDto(
      version: currentVersion,
      sessionId: session.sessionId,
      levelId: session.levelId,
      rows: session.board.rows,
      columns: session.board.columns,
      cells: cellDtos,
      activePalette: session.activePalette.map((c) => c.name).toList(),
      phaseName: session.phase.name,
      previousPhaseBeforePauseName: session.previousPhaseBeforePause?.name,
      selectedRow: session.selectedPosition?.row,
      selectedCol: session.selectedPosition?.col,
      mistakesCount: session.mistakesCount,
      maxMistakes: session.maxMistakes,
      hintsUsed: session.hintsUsed,
      hasUsedReplay: session.hasUsedReplay,
      memorizeDurationSeconds: session.memorizeDurationSeconds,
      memorizeRemainingSeconds: session.memorizeRemainingSeconds,
      replayRemainingSeconds: session.replayRemainingSeconds,
      elapsedSeconds: session.elapsedSeconds,
      goldTimeSeconds: session.goldTimeSeconds,
      silverTimeSeconds: session.silverTimeSeconds,
      updatedAtIso: DateTime.now().toIso8601String(),
    );
  }

  /// Converts DTO to MemorySession applying Phase 3D recovery rules:
  /// - Rule A (Memorize): Restart memorization countdown from full duration.
  /// - Rule B (Recall): Restore answers, mistakes, hints, elapsed time.
  /// - Rule C (Replay): Restore to recall with replay consumed (0 seconds remaining).
  /// - Rule D (Paused): Preserve pause state and prior phase.
  /// - Terminal sessions: Retained for crash recovery commit in GameController.
  MemorySession? toEntity() {
    final rawPhase = GamePhase.values.firstWhere(
      (p) => p.name == phaseName,
      orElse: () => GamePhase.ready,
    );

    final palette = activePalette
        .map((name) => GridColor.values.firstWhere(
              (c) => c.name == name,
              orElse: () => GridColor.crimsonRed,
            ))
        .toSet();

    final cellMap = <GridPosition, GridCell>{};
    for (final dto in cells) {
      final cell = dto.toEntity();
      cellMap[cell.position] = cell;
    }

    final board = MindGridBoard(
      rows: rows,
      columns: columns,
      cells: cellMap,
    );

    GamePhase? restoredPreviousPhase;
    if (previousPhaseBeforePauseName != null) {
      restoredPreviousPhase = GamePhase.values.firstWhere(
        (p) => p.name == previousPhaseBeforePauseName,
        orElse: () => GamePhase.recalling,
      );
    }

    GamePhase restoredPhase = rawPhase;
    int restoredMemorizeRemaining = memorizeRemainingSeconds;
    int restoredReplayRemaining = replayRemainingSeconds;
    bool restoredHasUsedReplay = hasUsedReplay;

    if (rawPhase == GamePhase.memorizing) {
      // Rule A: Safe memorization recovery: restart countdown from full duration
      restoredMemorizeRemaining = memorizeDurationSeconds;
    } else if (rawPhase == GamePhase.replaying) {
      // Rule C: Conservative replay recovery: transition to recalling with replay consumed
      restoredPhase = GamePhase.recalling;
      restoredReplayRemaining = 0;
      restoredHasUsedReplay = true;
    } else if (rawPhase == GamePhase.paused) {
      // Rule D: If paused during replay, reset replay safely to recalling
      if (restoredPreviousPhase == GamePhase.replaying) {
        restoredPreviousPhase = GamePhase.recalling;
        restoredReplayRemaining = 0;
        restoredHasUsedReplay = true;
      } else if (restoredPreviousPhase == GamePhase.memorizing) {
        // Safe restart for memorization
        restoredMemorizeRemaining = memorizeDurationSeconds;
      }
    }

    GridPosition? selectedPos;
    if (selectedRow != null && selectedCol != null) {
      selectedPos = GridPosition(selectedRow!, selectedCol!);
    }

    return MemorySession(
      sessionId: sessionId,
      levelId: levelId,
      board: board,
      activePalette: palette,
      phase: restoredPhase,
      previousPhaseBeforePause: restoredPreviousPhase,
      selectedPosition: selectedPos,
      mistakesCount: mistakesCount,
      maxMistakes: maxMistakes,
      hintsUsed: hintsUsed,
      hasUsedReplay: restoredHasUsedReplay,
      memorizeDurationSeconds: memorizeDurationSeconds,
      memorizeRemainingSeconds: restoredMemorizeRemaining,
      replayRemainingSeconds: restoredReplayRemaining,
      elapsedSeconds: elapsedSeconds,
      goldTimeSeconds: goldTimeSeconds,
      silverTimeSeconds: silverTimeSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': version,
        'session_id': sessionId,
        if (levelId != null) 'level_id': levelId,
        'rows': rows,
        'columns': columns,
        'cells': cells.map((c) => c.toJson()).toList(),
        'active_palette': activePalette,
        'phase': phaseName,
        'previous_phase': previousPhaseBeforePauseName,
        'selected_row': selectedRow,
        'selected_col': selectedCol,
        'mistakes_count': mistakesCount,
        'max_mistakes': maxMistakes,
        'hints_used': hintsUsed,
        'has_used_replay': hasUsedReplay,
        'memorize_duration_seconds': memorizeDurationSeconds,
        'memorize_remaining_seconds': memorizeRemainingSeconds,
        'replay_remaining_seconds': replayRemainingSeconds,
        'elapsed_seconds': elapsedSeconds,
        'gold_time_seconds': goldTimeSeconds,
        'silver_time_seconds': silverTimeSeconds,
        'updated_at': updatedAtIso,
      };

  factory SavedSessionDto.fromJson(Map<String, dynamic> json) {
    final rawCells = json['cells'] as List<dynamic>? ?? [];
    final cellsList = rawCells
        .map((c) => SavedGridCellDto.fromJson(c as Map<String, dynamic>))
        .toList();

    final rawPalette = json['active_palette'] as List<dynamic>? ?? [];
    final palette = rawPalette.map((p) => p.toString()).toList();

    return SavedSessionDto(
      version: json['version'] as int? ?? 1,
      sessionId: json['session_id'] as String? ?? '',
      levelId: json['level_id'] as String?,
      rows: json['rows'] as int? ?? 3,
      columns: json['columns'] as int? ?? 3,
      cells: cellsList,
      activePalette: palette,
      phaseName: json['phase'] as String? ?? 'ready',
      previousPhaseBeforePauseName: json['previous_phase'] as String?,
      selectedRow: json['selected_row'] as int?,
      selectedCol: json['selected_col'] as int?,
      mistakesCount: json['mistakes_count'] as int? ?? 0,
      maxMistakes: json['max_mistakes'] as int? ?? 3,
      hintsUsed: json['hints_used'] as int? ?? 0,
      hasUsedReplay: json['has_used_replay'] as bool? ?? false,
      memorizeDurationSeconds: json['memorize_duration_seconds'] as int? ?? 5,
      memorizeRemainingSeconds:
          json['memorize_remaining_seconds'] as int? ?? 5,
      replayRemainingSeconds: json['replay_remaining_seconds'] as int? ?? 0,
      elapsedSeconds: json['elapsed_seconds'] as int? ?? 0,
      goldTimeSeconds: json['gold_time_seconds'] as int? ?? 15,
      silverTimeSeconds: json['silver_time_seconds'] as int? ?? 30,
      updatedAtIso: json['updated_at'] as String? ??
          DateTime.now().toIso8601String(),
    );
  }
}
