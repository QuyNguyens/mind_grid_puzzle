import 'dart:async';

/// Callback invoked on each timer tick with the matching target sessionId.
typedef OnTimerTickCallback = void Function(String sessionId);

/// Dedicated gameplay timer controller managing monotonic time measurement and 1-second ticks safely.
///
/// Architectural guards:
/// - Eliminates Timer.periodic tick accumulation drift via a monotonic Stopwatch.
/// - Unaffected by device wall-clock adjustments.
/// - Accurately excludes paused / ad-presentation durations by stopping the Stopwatch.
/// - Prevents multiple concurrent running timers.
/// - Prevents stale asynchronous callbacks from updating replaced/restarted sessions.
/// - Supports pausing and resuming for app lifecycle management.
/// - Ensures safe disposal without leaking resources.
class GameTimerController {
  GameTimerController();

  Timer? _activeTimer;
  String? _activeSessionId;
  final Stopwatch _stopwatch = Stopwatch();
  int _baseElapsedSeconds = 0;
  int _lastRecordedElapsedSeconds = 0;
  bool _isPaused = false;
  bool _isDisposed = false;

  String? get activeSessionId => _activeSessionId;
  bool get isRunning => _activeTimer != null && _activeTimer!.isActive && !_isPaused;
  bool get isPaused => _isPaused;

  /// Current accurate monotonic elapsed seconds for the active session.
  /// Preserves the last recorded snapshot even after cancelTimer() is invoked.
  int get currentElapsedSeconds => _activeSessionId != null
      ? _baseElapsedSeconds + _stopwatch.elapsed.inSeconds
      : _lastRecordedElapsedSeconds;

  /// Returns the latest elapsed seconds for [sessionId] if currently active,
  /// or returns [fallbackSeconds] if this controller is not measuring [sessionId].
  int snapshotElapsedFor(String sessionId, {int fallbackSeconds = 0}) {
    if (_activeSessionId == sessionId) {
      return _baseElapsedSeconds + _stopwatch.elapsed.inSeconds;
    }
    return _lastRecordedElapsedSeconds > 0
        ? _lastRecordedElapsedSeconds
        : fallbackSeconds;
  }

  /// Starts or re-binds the timer loop to [sessionId].
  ///
  /// [initialElapsedSeconds] preserves pre-existing elapsed time (e.g. when resuming a restored session).
  void startTimer({
    required String sessionId,
    int initialElapsedSeconds = 0,
    required OnTimerTickCallback onTick,
  }) {
    if (_isDisposed) return;

    // Cancel any previous timer to ensure strictly one active timer instance
    cancelTimer();

    _activeSessionId = sessionId;
    _baseElapsedSeconds = initialElapsedSeconds;
    _lastRecordedElapsedSeconds = initialElapsedSeconds;
    _isPaused = false;
    _stopwatch.reset();
    _stopwatch.start();

    _activeTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isDisposed || _isPaused) return;

      // Stale callback guard: Ensure callback strictly belongs to current active session
      if (_activeSessionId == sessionId) {
        onTick(sessionId);
      } else {
        timer.cancel();
      }
    });
  }

  /// Pauses timer and freezes monotonic stopwatch without resetting session context.
  void pause() {
    _isPaused = true;
    _stopwatch.stop();
    _lastRecordedElapsedSeconds =
        _baseElapsedSeconds + _stopwatch.elapsed.inSeconds;
  }

  /// Resumes ticking and monotonic stopwatch for the current active session.
  void resume() {
    if (_isDisposed || _activeSessionId == null) return;
    _isPaused = false;
    _stopwatch.start();
  }

  /// Cancels the active timer, preserving the final elapsed snapshot.
  void cancelTimer() {
    _activeTimer?.cancel();
    _activeTimer = null;
    if (_activeSessionId != null) {
      _lastRecordedElapsedSeconds =
          _baseElapsedSeconds + _stopwatch.elapsed.inSeconds;
    }
    _activeSessionId = null;
    _isPaused = false;
    _stopwatch.stop();
    _stopwatch.reset();
    _baseElapsedSeconds = 0;
  }

  /// Safely disposes timer resources.
  void dispose() {
    _isDisposed = true;
    cancelTimer();
  }
}
