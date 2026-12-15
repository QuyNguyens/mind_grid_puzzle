import 'game_phase.dart';
import 'grid_color.dart';
import 'grid_position.dart';
import 'mind_grid_board.dart';
import 'session_metrics.dart';

/// Complete immutable domain state of an active or finished MindGrid session.
class MemorySession {
  const MemorySession({
    required this.sessionId,
    this.levelId,
    required this.board,
    required this.activePalette,
    this.phase = GamePhase.ready,
    this.previousPhaseBeforePause,
    this.selectedPosition,
    this.mistakesCount = 0,
    this.maxMistakes = 3,
    this.hintsUsed = 0,
    this.hasUsedReplay = false,
    this.memorizeDurationSeconds = 5,
    this.memorizeRemainingSeconds = 5,
    this.replayRemainingSeconds = 0,
    this.elapsedSeconds = 0,
    this.goldTimeSeconds = 15,
    this.silverTimeSeconds = 30,
  });

  /// Unique immutable session identifier (UUID v4).
  final String sessionId;

  /// Optional campaign level identifier (e.g., 'c1_l01') or null for sandbox/endless.
  final String? levelId;

  /// The immutable board state with targets, answers, and locked cells.
  final MindGridBoard board;

  /// The subset of colors active in this puzzle.
  final Set<GridColor> activePalette;

  /// Current game lifecycle phase.
  final GamePhase phase;

  /// Stores phase before entering pause state to allow accurate resumption.
  final GamePhase? previousPhaseBeforePause;

  /// Currently highlighted/focused cell coordinate awaiting palette submission.
  final GridPosition? selectedPosition;

  /// Total mistakes incurred during this session (0..3).
  final int mistakesCount;

  /// Maximum mistake allowance before failure (strictly 3).
  final int maxMistakes;

  /// Total count of hint assists consumed in this session.
  final int hintsUsed;

  /// Whether the single allowed Campaign Replay (3s peek) has been consumed.
  final bool hasUsedReplay;

  /// Configured memorization phase duration for this puzzle.
  final int memorizeDurationSeconds;

  /// Live countdown seconds remaining in memorization phase.
  final int memorizeRemainingSeconds;

  /// Live countdown seconds remaining during a 3-second Replay peek.
  final int replayRemainingSeconds;

  /// Total active gameplay time in seconds (memorization + reconstruction + replay peek).
  final int elapsedSeconds;

  /// Target time threshold in seconds for 3-star rating (Gold standard).
  final int goldTimeSeconds;

  /// Target time threshold in seconds for 2-star rating (Silver standard).
  final int silverTimeSeconds;

  bool get hasUsedHint => hintsUsed > 0;
  bool get isCompleted => phase == GamePhase.completed;
  bool get isFailed => phase == GamePhase.failed;
  bool get isTerminal => phase.isTerminal;
  bool get canAcceptInput => phase.canAcceptInput;

  /// Extracts clean snapshot of metrics for star evaluation and scoring.
  SessionMetrics get metrics => SessionMetrics(
        elapsedSeconds: elapsedSeconds,
        mistakesCount: mistakesCount,
        hintsUsed: hintsUsed,
        hasUsedHint: hasUsedHint,
        hasUsedReplay: hasUsedReplay,
        isCompleted: isCompleted,
        isFailed: isFailed,
      );

  MemorySession copyWith({
    String? sessionId,
    String? levelId,
    bool clearLevelId = false,
    MindGridBoard? board,
    Set<GridColor>? activePalette,
    GamePhase? phase,
    GamePhase? previousPhaseBeforePause,
    bool clearPreviousPhase = false,
    GridPosition? selectedPosition,
    bool clearSelectedPosition = false,
    int? mistakesCount,
    int? maxMistakes,
    int? hintsUsed,
    bool? hasUsedReplay,
    int? memorizeDurationSeconds,
    int? memorizeRemainingSeconds,
    int? replayRemainingSeconds,
    int? elapsedSeconds,
    int? goldTimeSeconds,
    int? silverTimeSeconds,
  }) {
    return MemorySession(
      sessionId: sessionId ?? this.sessionId,
      levelId: clearLevelId ? null : (levelId ?? this.levelId),
      board: board ?? this.board,
      activePalette: activePalette ?? this.activePalette,
      phase: phase ?? this.phase,
      previousPhaseBeforePause: clearPreviousPhase
          ? null
          : (previousPhaseBeforePause ?? this.previousPhaseBeforePause),
      selectedPosition: clearSelectedPosition
          ? null
          : (selectedPosition ?? this.selectedPosition),
      mistakesCount: mistakesCount ?? this.mistakesCount,
      maxMistakes: maxMistakes ?? this.maxMistakes,
      hintsUsed: hintsUsed ?? this.hintsUsed,
      hasUsedReplay: hasUsedReplay ?? this.hasUsedReplay,
      memorizeDurationSeconds:
          memorizeDurationSeconds ?? this.memorizeDurationSeconds,
      memorizeRemainingSeconds:
          memorizeRemainingSeconds ?? this.memorizeRemainingSeconds,
      replayRemainingSeconds:
          replayRemainingSeconds ?? this.replayRemainingSeconds,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      goldTimeSeconds: goldTimeSeconds ?? this.goldTimeSeconds,
      silverTimeSeconds: silverTimeSeconds ?? this.silverTimeSeconds,
    );
  }
}
