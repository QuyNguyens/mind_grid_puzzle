import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/uuid_generator.dart';
import '../../campaign/application/campaign_providers.dart';
import '../../campaign/domain/entities/campaign_progress.dart';
import '../../campaign/domain/entities/puzzle_level.dart';
import '../../campaign/domain/repositories/campaign_progress_repository.dart';
import '../../campaign/domain/repositories/level_repository.dart';
import '../../resources/application/resource_providers.dart';
import '../../resources/domain/repositories/daily_play_repository.dart';
import '../../resources/domain/repositories/level_resource_repository.dart';
import '../domain/engine/memory_engine.dart';
import '../domain/entities/cell_status.dart';
import '../domain/entities/game_phase.dart';
import '../domain/entities/grid_cell.dart';
import '../domain/entities/grid_color.dart';
import '../domain/entities/grid_position.dart';
import '../domain/entities/memory_session.dart';
import '../domain/entities/mind_grid_board.dart';
import '../domain/repositories/game_session_repository.dart';
import '../domain/services/star_rating_rules.dart';
import 'game_providers.dart';
import 'game_timer_controller.dart';

/// Result status of attempting to start a campaign level.
enum LevelStartResult {
  /// The level was successfully started.
  started,

  /// The level is already actively being played in the current session.
  alreadyActive,

  /// The requested level is locked according to campaign progress.
  locked,

  /// The previous terminal session failed to commit and cannot be overwritten.
  uncommittedTerminalFailure,

  /// Another non-terminal session is already active and cannot be silently overwritten.
  activeSessionConflict,

  /// The requested level ID does not exist in [LevelRepository].
  invalidLevel,

  /// Controller or persistence initialization failed.
  initializationFailed,

  /// Daily play attempts are exhausted (0 remaining).
  noDailyAttempts;

  /// Whether the level is now ready to play (freshly started or already active).
  bool get isSuccess =>
      this == LevelStartResult.started ||
      this == LevelStartResult.alreadyActive;

  /// Whether the start request was rejected.
  bool get isRejected => !isSuccess;
}

/// Outcome of validating and processing a confirmed restart request.
enum RestartAuthorizationResult {
  /// Consumed 1 attempt and restarted immediately (attempts remaining >= 1).
  restarted,

  /// Consumed 1 attempt dropping balance to 0. Restart is blocked pending Rewarded Ad.
  requiresAdAfterDeduction,

  /// Zero attempts available. No attempt deducted. Restart is blocked pending Rewarded Ad.
  requiresAdZeroBalance,
}

/// Riverpod 3 Notifier coordinating MindGrid gameplay, monotonic timing, and persistence.
class GameController extends Notifier<MemorySession> {
  late final MemoryEngine _engine;
  late final GameTimerController _timerController;
  late final GameSessionRepository _sessionRepo;
  late final CampaignProgressRepository _campaignRepo;
  late final LevelRepository _levelRepo;
  late final DailyPlayRepository _dailyPlayRepo;
  late final LevelResourceRepository _levelResourceRepo;

  /// In-memory idempotency guard preventing duplicate result commitments.
  final Set<String> _committedSessionIds = {};

  /// In-flight guard preventing concurrent duplicate commit executions.
  final Set<String> _inFlightCommitSessionIds = {};

  /// In-flight completers allowing UI to await asynchronous terminal commit completion safely.
  final Map<String, Completer<bool>> _commitCompleters = {};

  /// In-flight restoration Future ensuring initialization completes before starting a level.
  Future<bool>? _restoreFuture;

  /// Flag indicating whether active session restoration has run.
  bool _isRestored = false;

  /// Serialization queue ensuring concurrent startLevel requests do not conflict.
  Future<void> _startLock = Future.value();

  @override
  MemorySession build() {
    _engine = ref.watch(memoryEngineProvider);
    _timerController = ref.watch(gameTimerControllerProvider);
    _sessionRepo = ref.watch(gameSessionRepositoryProvider);
    _campaignRepo = ref.watch(campaignProgressRepositoryProvider);
    _levelRepo = ref.watch(levelRepositoryProvider);
    _dailyPlayRepo = ref.watch(dailyPlayRepositoryProvider);
    _levelResourceRepo = ref.watch(levelResourceRepositoryProvider);

    // Default 3x3 demonstration board for foundation testing
    final defaultBoard = MindGridBoard.fromTargetMatrix([
      [GridColor.crimsonRed, GridColor.cobaltBlue, GridColor.emeraldGreen],
      [GridColor.amberYellow, GridColor.amethystPurple, GridColor.cyanGlow],
      [GridColor.neonOrange, GridColor.crimsonRed, GridColor.cobaltBlue],
    ]);

    final defaultSession = MemorySession(
      sessionId: UuidGenerator.generateV4(),
      levelId: 'c1_l01',
      board: defaultBoard,
      activePalette: {
        GridColor.crimsonRed,
        GridColor.cobaltBlue,
        GridColor.emeraldGreen,
        GridColor.amberYellow,
        GridColor.amethystPurple,
        GridColor.cyanGlow,
        GridColor.neonOrange,
      },
      phase: GamePhase.ready,
      memorizeDurationSeconds: 5,
      memorizeRemainingSeconds: 5,
      goldTimeSeconds: 15,
      silverTimeSeconds: 30,
    );

    return defaultSession;
  }

  /// Starts a new gameplay session with a given board and configuration.
  void startNewGame({
    required MindGridBoard board,
    String? levelId,
    int memorizeDurationSeconds = 5,
    Set<GridColor>? palette,
    int goldTimeSeconds = 15,
    int silverTimeSeconds = 30,
  }) {
    _timerController.cancelTimer();

    // Derive active palette from target board cells if not explicitly provided
    final activePalette = palette ??
        board.cells.values.map((cell) => cell.targetColor).toSet();

    final newSession = MemorySession(
      sessionId: UuidGenerator.generateV4(),
      levelId: levelId,
      board: board,
      activePalette: activePalette,
      phase: GamePhase.ready,
      memorizeDurationSeconds: memorizeDurationSeconds,
      memorizeRemainingSeconds: memorizeDurationSeconds,
      goldTimeSeconds: goldTimeSeconds,
      silverTimeSeconds: silverTimeSeconds,
    );

    final startedSession = _engine.startSession(newSession);
    state = startedSession;

    _timerController.startTimer(
      sessionId: startedSession.sessionId,
      initialElapsedSeconds: 0,
      onTick: _onTimerTick,
    );

    _sessionRepo.saveActiveSession(startedSession);
  }

  /// Starts a campaign level using its validated [PuzzleLevel] specification.
  /// Enforces campaign progression authorization, initialization synchronization,
  /// and session overwrite protection.
  Future<LevelStartResult> startLevel(PuzzleLevel level) {
    final next = _startLock.then((_) => _executeStartLevel(level));
    _startLock = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<LevelStartResult> _executeStartLevel(PuzzleLevel level) async {
    // 1. Initialization synchronization: Ensure persistence restoration is complete
    if (!_isRestored) {
      if (_restoreFuture != null) {
        await _restoreFuture;
      } else {
        await restoreActiveSession();
      }
    }

    // 2. Terminal session safety: Await/finalize commit if current session is terminal and uncommitted
    if (state.isTerminal && !_committedSessionIds.contains(state.sessionId)) {
      final commitSuccess = await retryTerminalCommit(state.sessionId);
      if (!commitSuccess) {
        // Do not overwrite an uncommitted, recoverable terminal session
        return LevelStartResult.uncommittedTerminalFailure;
      }
    }

    // 3. Active non-terminal session protection:
    if (!state.isTerminal && state.phase != GamePhase.ready) {
      if (state.levelId == level.id) {
        // Same level already active: preserve session without reset
        if (state.phase == GamePhase.paused) {
          resumeGame();
        }
        return LevelStartResult.alreadyActive;
      } else {
        // Different level active: reject to prevent silent overwrite
        return LevelStartResult.activeSessionConflict;
      }
    }

    // 4. Programmatic authorization check against authoritative CampaignProgress
    CampaignProgress progress;
    try {
      progress = await _campaignRepo.getProgress();
    } catch (_) {
      return LevelStartResult.initializationFailed;
    }

    if (!progress.isLevelUnlocked(level.id)) {
      return LevelStartResult.locked;
    }

    // 5. Daily play allowance check: Verify player has at least 1 attempt available
    final remainingAttempts = await _dailyPlayRepo.getRemainingAttempts();
    if (remainingAttempts <= 0) {
      return LevelStartResult.noDailyAttempts;
    }

    // 6. Authorized and safe: start the gameplay session
    startNewGame(
      board: level.createInitialBoard(),
      levelId: level.id,
      memorizeDurationSeconds: level.memorizeDurationSeconds,
      palette: level.availableColors,
      goldTimeSeconds: level.goldTimeSeconds,
      silverTimeSeconds: level.silverTimeSeconds,
    );
    return LevelStartResult.started;
  }

  /// Starts a campaign level by resolving its canonical ID in [LevelRepository].
  /// Returns [LevelStartResult.invalidLevel] if [levelId] is not found.
  Future<LevelStartResult> startLevelById(String levelId) async {
    final level = _levelRepo.getLevelById(levelId);
    if (level == null) {
      return LevelStartResult.invalidLevel;
    }
    return startLevel(level);
  }

  /// Attempts to restore an interrupted active session from local storage.
  /// If a recovered session is terminal (e.g. from an uncompleted commit before crash),
  /// it finalizes commit and returns false.
  /// Returns true if an active non-terminal gameplay session was restored.
  Future<bool> restoreActiveSession() {
    if (_isRestored) {
      return Future.value(false);
    }
    if (_restoreFuture != null) {
      return _restoreFuture!;
    }
    _restoreFuture = _doRestoreActiveSession();
    return _restoreFuture!;
  }

  Future<bool> _doRestoreActiveSession() async {
    try {
      final saved = await _sessionRepo.loadActiveSession();
      if (saved == null) {
        _isRestored = true;
        return false;
      }

      if (saved.isTerminal) {
        // Crash recovery: A terminal session was left in storage.
        // Re-run commit safely (idempotent) and clear storage.
        final commitSuccess = await _commitTerminalResult(saved);
        if (!commitSuccess) {
          // Retain terminal session in memory so it can be retried and not overwritten
          state = saved;
          _isRestored = true;
          return false;
        }
        _isRestored = true;
        return false;
      }

      _timerController.cancelTimer();
      state = saved;

      if (saved.phase == GamePhase.memorizing ||
          saved.phase == GamePhase.recalling ||
          saved.phase == GamePhase.replaying) {
        _timerController.startTimer(
          sessionId: saved.sessionId,
          initialElapsedSeconds: saved.elapsedSeconds,
          onTick: _onTimerTick,
        );
      } else if (saved.phase == GamePhase.paused) {
        _timerController.startTimer(
          sessionId: saved.sessionId,
          initialElapsedSeconds: saved.elapsedSeconds,
          onTick: _onTimerTick,
        );
        _timerController.pause();
      }

      _isRestored = true;
      return true;
    } catch (_) {
      _isRestored = true;
      return false;
    } finally {
      _restoreFuture = null;
    }
  }

  /// Internal timer tick handler guarding against stale callbacks and drift.
  void _onTimerTick(String sessionId) {
    if (state.sessionId != sessionId || state.isTerminal) {
      _timerController.cancelTimer();
      return;
    }

    final monotonicElapsed = _timerController.currentElapsedSeconds;

    MemorySession updated = state;
    if (state.phase == GamePhase.memorizing) {
      updated = _engine.tickMemorizeCountdown(state).copyWith(
            elapsedSeconds: monotonicElapsed,
          );
    } else if (state.phase == GamePhase.replaying) {
      updated = _engine.tickReplayCountdown(state).copyWith(
            elapsedSeconds: monotonicElapsed,
          );
    } else if (state.phase == GamePhase.recalling) {
      updated = _engine.tickReconstructionElapsed(state).copyWith(
            elapsedSeconds: monotonicElapsed,
          );
    }

    _handleStateTransition(updated);
  }

  /// Synchronizes the latest monotonic elapsed gameplay time into [session].
  MemorySession _syncElapsed(MemorySession session) {
    final liveElapsed = _timerController.snapshotElapsedFor(
      session.sessionId,
      fallbackSeconds: session.elapsedSeconds,
    );
    if (liveElapsed > session.elapsedSeconds) {
      return session.copyWith(elapsedSeconds: liveElapsed);
    }
    return session;
  }

  /// Centralized state transition handler handling timer, safe result commit, and persistence.
  void _handleStateTransition(MemorySession updatedSession) {
    final syncedSession = _syncElapsed(updatedSession);
    state = syncedSession;

    if (syncedSession.isTerminal) {
      _timerController.cancelTimer();
      // Persist terminal state to disk first so that if process crashes during commit,
      // the finished level can still be recovered and committed on next launch.
      _sessionRepo.saveActiveSession(syncedSession);
      _commitTerminalResult(syncedSession);
    } else {
      _sessionRepo.saveActiveSession(syncedSession);
    }
  }

  /// Safe, idempotent result commitment for terminal sessions.
  ///
  /// Concurrency and retry invariant:
  /// - Prevents concurrent duplicate execution using in-flight lock.
  /// - Persists campaign progress FIRST.
  /// - Only purges active session from disk AFTER confirmed campaign progress write.
  /// - If campaign persistence fails, active session remains on disk and commit can be retried.
  /// - On confirmed success, marks session committed so duplicate attempts are ignored.
  Future<bool> _commitTerminalResult(MemorySession terminalSession) async {
    final sessionId = terminalSession.sessionId;

    // 1. Idempotency guard: Never commit a terminal session more than once
    if (_committedSessionIds.contains(sessionId)) return true;

    // 2. Concurrency guard: Prevent concurrent in-flight commit attempts
    if (_inFlightCommitSessionIds.contains(sessionId)) {
      final activeCompleter = _commitCompleters[sessionId];
      if (activeCompleter != null) {
        return activeCompleter.future;
      }
      return false;
    }
    _inFlightCommitSessionIds.add(sessionId);

    final completer = Completer<bool>();
    _commitCompleters[sessionId] = completer;

    try {
      // 3. For completed campaign levels, persist campaign progress FIRST
      if (terminalSession.isCompleted && terminalSession.levelId != null) {
        final stars = StarRatingRules.calculateStars(
          metrics: terminalSession.metrics,
          goldTimeSeconds: terminalSession.goldTimeSeconds,
          silverTimeSeconds: terminalSession.silverTimeSeconds,
        );

        await _campaignRepo.recordLevelCompletion(
          levelId: terminalSession.levelId!,
          earnedStars: stars,
          elapsedSeconds: terminalSession.elapsedSeconds,
        );

        // Synchronize in-memory reactive provider state
        await ref.read(campaignProgressProvider.notifier).refresh();
      }

      // 4. ONLY AFTER campaign progress is safely persisted, purge active session
      // if it strictly matches this terminal session. Never deletes newer sessions.
      await _sessionRepo.clearActiveSessionIfMatches(sessionId);

      // 5. Mark session as successfully committed
      _committedSessionIds.add(sessionId);
      if (!completer.isCompleted) completer.complete(true);
      return true;
    } catch (_) {
      // Storage write failure:
      // Do not mark as committed so retry is permitted.
      // Active session was NOT deleted, so it remains recoverable.
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } finally {
      _inFlightCommitSessionIds.remove(sessionId);
      _commitCompleters.remove(sessionId);
    }
  }

  /// Returns true if the specified [sessionId] has successfully finished its terminal commit.
  bool isSessionCommitted(String sessionId) => _committedSessionIds.contains(sessionId);

  /// Returns true if the specified [sessionId] is currently executing an asynchronous terminal commit.
  bool isCommitInFlight(String sessionId) => _inFlightCommitSessionIds.contains(sessionId);

  /// Retries terminal result persistence for [sessionId] if a previous attempt failed.
  ///
  /// Concurrency & Idempotency:
  /// - Returns true immediately if [sessionId] is already committed.
  /// - Awaits the active completer if a commit is currently in flight.
  /// - If not committed and not in flight, resolves the verified terminal session
  ///   (from state or storage) and starts a new commit attempt.
  /// - Leaves the terminal session recoverable if retry fails.
  Future<bool> retryTerminalCommit(String sessionId) async {
    // 1. If already committed, return true immediately (idempotent)
    if (_committedSessionIds.contains(sessionId)) return true;

    // 2. If a commit is already in-flight, await its completion
    final activeCompleter = _commitCompleters[sessionId];
    if (activeCompleter != null) {
      return activeCompleter.future;
    }

    // 3. Resolve and verify the authoritative terminal session
    MemorySession? targetSession;
    if (state.sessionId == sessionId && state.isTerminal) {
      targetSession = state;
    } else {
      final saved = await _sessionRepo.loadActiveSession();
      if (saved != null && saved.sessionId == sessionId && saved.isTerminal) {
        targetSession = saved;
      }
    }

    if (targetSession == null) {
      return false;
    }

    // 4. Initiate a new commit attempt and await its result
    return _commitTerminalResult(targetSession);
  }

  /// Awaits completion of terminal commit execution for [sessionId].
  /// If commit has not succeeded and is not in-flight, initiates a retry attempt.
  Future<bool> awaitTerminalCommit(String sessionId) async {
    return retryTerminalCommit(sessionId);
  }

  /// Indicates whether the session is currently holding in paused state
  /// after exhausting all 3 shields, awaiting player's decision to watch
  /// a Rewarded Ad to restore shields or confirm defeat.
  bool get isRevivalPending =>
      state.mistakesCount >= state.maxMistakes &&
      state.phase == GamePhase.paused &&
      !state.isCompleted;

  /// Selects a grid position for coloring.
  void selectCell(GridPosition pos) {
    final updated = _engine.selectCell(state, pos);
    _handleStateTransition(updated);
  }

  /// Clears cell selection.
  void unselectCell() {
    final updated = _engine.unselectCell(state);
    _handleStateTransition(updated);
  }

  /// Submits player's color choice to the selected cell.
  void submitColor(GridColor color) {
    final updated = _engine.submitColor(state, color);
    if (updated.mistakesCount >= updated.maxMistakes && !updated.isCompleted) {
      _timerController.pause();
      final revivalPendingSession = updated.copyWith(
        phase: GamePhase.paused,
      );
      _handleStateTransition(revivalPendingSession);
      return;
    }
    _handleStateTransition(updated);
  }

  /// Directly applies a color to a specific grid cell position.
  /// Reuses existing MemoryEngine validation, mistake tracking,
  /// pattern match locking, terminal completion/failure detection,
  /// and persistence.
  void applyColorToCell(GridPosition pos, GridColor color) {
    if (!state.canAcceptInput) return;
    final updated = _engine.submitColor(state, color, targetPosition: pos);
    final cleaned = updated.copyWith(clearSelectedPosition: true);
    if (cleaned.mistakesCount >= cleaned.maxMistakes && !cleaned.isCompleted) {
      // 3rd mistake reached: Hold in paused phase BEFORE terminal commit
      // to offer Shield Revival opportunity via Rewarded Ad.
      _timerController.pause();
      final revivalPendingSession = cleaned.copyWith(
        phase: GamePhase.paused,
      );
      _handleStateTransition(revivalPendingSession);
      return;
    }
    _handleStateTransition(cleaned);
  }

  /// Restores exactly 3 shields, clears incorrect cell guesses,
  /// resumes gameplay and monotonic timer.
  Future<void> reviveShields() async {
    if (state.mistakesCount < state.maxMistakes) return;

    final cleanedBoard = MindGridBoard(
      rows: state.board.rows,
      columns: state.board.columns,
      cells: state.board.cells.map((pos, cell) {
        if (cell.status == CellStatus.incorrect) {
          return MapEntry(
            pos,
            GridCell(
              position: pos,
              targetColor: cell.targetColor,
              playerColor: null,
              status: CellStatus.empty,
            ),
          );
        }
        return MapEntry(pos, cell);
      }),
    );

    final revivedSession = state.copyWith(
      board: cleanedBoard,
      mistakesCount: 0,
      phase: GamePhase.recalling,
      clearSelectedPosition: true,
    );

    if (state.levelId != null) {
      await _levelResourceRepo.recordShieldRevival(state.levelId!);
      ref
          .read(levelResourceNotifierProvider(state.levelId!).notifier)
          .recordShieldRevival();
    }

    _handleStateTransition(revivedSession);
    _timerController.resume();
  }

  /// Confirms defeat when player declines or cannot watch a Rewarded Ad,
  /// consumes 1 daily play attempt, marks session as failed, and commits terminal result.
  Future<void> confirmDefeatAndCommitLoss() async {
    if (state.phase == GamePhase.failed) return;

    // Deduct 1 daily play attempt for level loss (idempotently)
    await _dailyPlayRepo.consumeAttempt(
      sessionId: state.sessionId,
      reason: 'level_loss',
    );
    await ref.read(dailyPlayNotifierProvider.notifier).refresh();

    final failedSession = state.copyWith(
      phase: GamePhase.failed,
      clearSelectedPosition: true,
    );
    _handleStateTransition(failedSession);
  }

  /// Consumes a Hint assist revealing exactly one cell.
  void useHint() {
    final updated = _engine.applyHint(state);
    _handleStateTransition(updated);
  }

  /// Triggers a 3-second Replay peek of the target pattern.
  void triggerReplay({bool allowRewarded = false}) {
    final updated = _engine.startReplay(state, allowRewarded: allowRewarded);
    _handleStateTransition(updated);
  }

  /// Manually finishes memorization to start reconstruction immediately.
  void skipMemorization() {
    if (state.phase != GamePhase.memorizing) return;
    final updated = _engine.finishMemorization(state);
    _handleStateTransition(updated);
  }

  /// Pauses the session (e.g. app backgrounded or modal presented).
  void pauseGame() {
    if (state.isTerminal) return;
    _timerController.pause();
    final updated = _engine.pauseSession(state);
    _handleStateTransition(updated);
  }

  /// Resumes the session.
  void resumeGame() {
    if (state.phase != GamePhase.paused) return;
    final updated = _engine.resumeSession(state);
    _timerController.resume();
    _handleStateTransition(updated);
  }

  /// Atomically consumes 1 daily play attempt and restarts the level.
  Future<bool> restartCurrentGameWithAttemptConsumption() async {
    final success = await _dailyPlayRepo.consumeAttempt(
      sessionId: '${state.sessionId}_restart_${DateTime.now().millisecondsSinceEpoch}',
      reason: 'restart_level',
    );
    if (!success) return false;
    await ref.read(dailyPlayNotifierProvider.notifier).refresh();
    restartCurrentGame();
    return true;
  }

  /// Validates daily play attempt balance and authorizes level restart.
  ///
  /// - Case A (remaining >= 2): Consumes 1 attempt and executes [restartCurrentGame] immediately.
  /// - Case B (remaining == 1): Consumes 1 attempt (dropping balance to 0) and blocks restart
  ///   until a Rewarded Ad is completed.
  /// - Case C (remaining <= 0): Consumes nothing and blocks restart until a Rewarded Ad is completed.
  Future<RestartAuthorizationResult> processConfirmedRestart() async {
    final remaining = await _dailyPlayRepo.getRemainingAttempts();
    if (remaining <= 0) {
      return RestartAuthorizationResult.requiresAdZeroBalance;
    } else if (remaining == 1) {
      final success = await _dailyPlayRepo.consumeAttempt(
        sessionId: '${state.sessionId}_restart_${DateTime.now().millisecondsSinceEpoch}',
        reason: 'restart_level',
      );
      await ref.read(dailyPlayNotifierProvider.notifier).refresh();
      if (!success) {
        return RestartAuthorizationResult.requiresAdZeroBalance;
      }
      return RestartAuthorizationResult.requiresAdAfterDeduction;
    } else {
      final success = await _dailyPlayRepo.consumeAttempt(
        sessionId: '${state.sessionId}_restart_${DateTime.now().millisecondsSinceEpoch}',
        reason: 'restart_level',
      );
      await ref.read(dailyPlayNotifierProvider.notifier).refresh();
      if (!success) {
        return RestartAuthorizationResult.requiresAdZeroBalance;
      }
      restartCurrentGame();
      return RestartAuthorizationResult.restarted;
    }
  }

  /// Restarts the current level from scratch with a fresh session ID.
  void restartCurrentGame() {
    if (state.isTerminal && !_committedSessionIds.contains(state.sessionId)) {
      _commitTerminalResult(state);
    }
    startNewGame(
      levelId: state.levelId,
      board: MindGridBoard.fromTargetMatrix(
        List.generate(
          state.board.rows,
          (r) => List.generate(
            state.board.columns,
            (c) => state.board.getCellAt(r, c).targetColor,
          ),
        ),
      ),
      memorizeDurationSeconds: state.memorizeDurationSeconds,
      palette: state.activePalette,
      goldTimeSeconds: state.goldTimeSeconds,
      silverTimeSeconds: state.silverTimeSeconds,
    );
  }
}
