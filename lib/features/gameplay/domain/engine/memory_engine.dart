import '../entities/cell_status.dart';
import '../entities/game_phase.dart';
import '../entities/grid_color.dart';
import '../entities/grid_position.dart';
import '../entities/memory_session.dart';

/// Pure Dart domain engine orchestrating MindGrid memory puzzle rules.
///
/// Strictly decoupled from:
/// - Flutter widgets / BuildContext
/// - SharedPreferences / Persistence
/// - Audio / Haptics
/// - AdMob SDK
/// - Async Timer mechanisms
///
/// All operations return new immutable MemorySession states without mutating targets.
class MemoryEngine {
  const MemoryEngine();

  /// Starts a newly created or ready session into the memorization phase.
  MemorySession startSession(MemorySession session) {
    if (session.phase != GamePhase.ready && session.phase != GamePhase.paused) {
      return session;
    }

    return session.copyWith(
      phase: GamePhase.memorizing,
      memorizeRemainingSeconds: session.memorizeDurationSeconds,
      clearSelectedPosition: true,
    );
  }

  /// Concludes the memorization phase and exposes the hidden reconstruction grid.
  MemorySession finishMemorization(MemorySession session) {
    if (session.phase != GamePhase.memorizing) {
      return session;
    }

    return session.copyWith(
      phase: GamePhase.recalling,
      memorizeRemainingSeconds: 0,
      clearSelectedPosition: true,
    );
  }

  /// Selects a grid coordinate for color assignment.
  /// Rejects locked cells and non-recalling phases.
  MemorySession selectCell(MemorySession session, GridPosition position) {
    if (!session.canAcceptInput) return session;

    final cell = session.board.tryGetCell(position);
    if (cell == null || cell.isLocked) {
      return session;
    }

    // Toggle off if clicking the currently selected cell
    if (session.selectedPosition == position) {
      return session.copyWith(clearSelectedPosition: true);
    }

    return session.copyWith(selectedPosition: position);
  }

  /// Clears the currently selected grid coordinate.
  MemorySession unselectCell(MemorySession session) {
    if (session.selectedPosition == null) return session;
    return session.copyWith(clearSelectedPosition: true);
  }

  /// Submits a player color selection to the currently selected or specified cell.
  ///
  /// Mistake rules (Section 3.E):
  /// - Maximum allowance: 3 mistakes.
  /// - 1st & 2nd mistakes increment the count.
  /// - 3rd mistake immediately transitions session to failed.
  /// - Locked cells can never be modified.
  /// - Terminal sessions reject input.
  MemorySession submitColor(
    MemorySession session,
    GridColor color, {
    GridPosition? targetPosition,
  }) {
    if (!session.canAcceptInput) return session;

    final pos = targetPosition ?? session.selectedPosition;
    if (pos == null) return session;

    final currentCell = session.board.tryGetCell(pos);
    if (currentCell == null || currentCell.isLocked) {
      return session;
    }

    // Validate against target pattern
    final isCorrect = color == currentCell.targetColor;

    if (isCorrect) {
      // Correct answer: Lock cell permanently
      final updatedCell = currentCell.copyWith(
        playerColor: color,
        status: CellStatus.lockedCorrect,
      );
      final updatedBoard = session.board.withUpdatedCell(updatedCell);

      final isAllDone = updatedBoard.isAllLockedCorrect;

      return session.copyWith(
        board: updatedBoard,
        phase: isAllDone ? GamePhase.completed : GamePhase.recalling,
        clearSelectedPosition: true,
      );
    } else {
      // Guard against re-submitting identical incorrect color on an already incorrect cell
      if (currentCell.status == CellStatus.incorrect &&
          currentCell.playerColor == color) {
        return session;
      }

      // Incorrect answer: Record mistake
      final newMistakes = session.mistakesCount + 1;
      final updatedCell = currentCell.copyWith(
        playerColor: color,
        status: CellStatus.incorrect,
      );
      final updatedBoard = session.board.withUpdatedCell(updatedCell);

      if (newMistakes >= session.maxMistakes) {
        // Third mistake: Session Failure
        return session.copyWith(
          board: updatedBoard,
          mistakesCount: newMistakes,
          phase: GamePhase.failed,
          clearSelectedPosition: true,
        );
      } else {
        return session.copyWith(
          board: updatedBoard,
          mistakesCount: newMistakes,
          phase: GamePhase.recalling,
        );
      }
    }
  }

  /// Consumes a Hint assist (Section 3.F).
  ///
  /// Rules:
  /// - Fills exactly ONE unanswered cell with its correct target color.
  /// - Never modifies an already locked cell.
  /// - Prioritizes completely empty cells first (no player color).
  /// - If all unlocked cells have incorrect guesses, chooses the first unlocked cell.
  /// - Locks the revealed cell and increments hintsUsed.
  /// - Detects completion if the hint locks the final cell.
  MemorySession applyHint(MemorySession session) {
    if (!session.canAcceptInput) return session;

    final emptyList = session.board.emptyPositions;
    final unlockedList = session.board.unlockedPositions;

    if (unlockedList.isEmpty) return session;

    // Prioritize empty cells first; fallback to any unlocked cell
    final targetPos = emptyList.isNotEmpty ? emptyList.first : unlockedList.first;
    final targetCell = session.board.getCell(targetPos);

    final lockedCell = targetCell.copyWith(
      playerColor: targetCell.targetColor,
      status: CellStatus.lockedCorrect,
    );

    final updatedBoard = session.board.withUpdatedCell(lockedCell);
    final isAllDone = updatedBoard.isAllLockedCorrect;

    return session.copyWith(
      board: updatedBoard,
      hintsUsed: session.hintsUsed + 1,
      phase: isAllDone ? GamePhase.completed : GamePhase.recalling,
      clearSelectedPosition:
          session.selectedPosition == targetPos ? true : false,
    );
  }

  /// Initiates a 3-second Replay peek of the original pattern (Section 3.G).
  ///
  /// Rules:
  /// - One free replay allowed per session, or additional via Rewarded Ads.
  /// - Only accessible during recalling phase.
  /// - Does not modify original target pattern or player's answers.
  MemorySession startReplay(
    MemorySession session, {
    bool allowRewarded = false,
  }) {
    if ((session.hasUsedReplay && !allowRewarded) ||
        session.phase != GamePhase.recalling) {
      return session;
    }

    return session.copyWith(
      phase: GamePhase.replaying,
      hasUsedReplay: true,
      replayRemainingSeconds: 3,
      clearSelectedPosition: true,
    );
  }

  /// Concludes the 3-second Replay peek and returns to the reconstruction phase.
  MemorySession finishReplay(MemorySession session) {
    if (session.phase != GamePhase.replaying) {
      return session;
    }

    return session.copyWith(
      phase: GamePhase.recalling,
      replayRemainingSeconds: 0,
    );
  }

  /// Pauses the active session for app backgrounding/lifecycle transitions.
  MemorySession pauseSession(MemorySession session) {
    if (session.isTerminal || session.phase == GamePhase.paused) {
      return session;
    }

    return session.copyWith(
      phase: GamePhase.paused,
      previousPhaseBeforePause: session.phase,
    );
  }

  /// Resumes a paused session back to its previous active phase.
  MemorySession resumeSession(MemorySession session) {
    if (session.phase != GamePhase.paused) {
      return session;
    }

    final restorePhase =
        session.previousPhaseBeforePause ?? GamePhase.recalling;

    return session.copyWith(
      phase: restorePhase,
      clearPreviousPhase: true,
    );
  }

  /// Fails the session immediately.
  MemorySession failSession(MemorySession session) {
    if (session.isTerminal) return session;
    return session.copyWith(
      phase: GamePhase.failed,
      clearSelectedPosition: true,
    );
  }

  /// Completes the session immediately.
  MemorySession completeSession(MemorySession session) {
    if (session.isTerminal) return session;
    return session.copyWith(
      phase: GamePhase.completed,
      clearSelectedPosition: true,
    );
  }

  /// Pure state update for the memorization countdown tick.
  MemorySession tickMemorizeCountdown(MemorySession session) {
    if (session.phase != GamePhase.memorizing) return session;

    final newRemaining = session.memorizeRemainingSeconds - 1;
    final newElapsed = session.elapsedSeconds + 1;

    if (newRemaining <= 0) {
      return finishMemorization(session).copyWith(elapsedSeconds: newElapsed);
    }

    return session.copyWith(
      memorizeRemainingSeconds: newRemaining,
      elapsedSeconds: newElapsed,
    );
  }

  /// Pure state update for the 3-second replay countdown tick.
  MemorySession tickReplayCountdown(MemorySession session) {
    if (session.phase != GamePhase.replaying) return session;

    final newRemaining = session.replayRemainingSeconds - 1;
    final newElapsed = session.elapsedSeconds + 1;

    if (newRemaining <= 0) {
      return finishReplay(session).copyWith(elapsedSeconds: newElapsed);
    }

    return session.copyWith(
      replayRemainingSeconds: newRemaining,
      elapsedSeconds: newElapsed,
    );
  }

  /// Pure state update for active reconstruction elapsed time measurement.
  MemorySession tickReconstructionElapsed(MemorySession session) {
    if (session.phase != GamePhase.recalling) return session;

    return session.copyWith(
      elapsedSeconds: session.elapsedSeconds + 1,
    );
  }
}
