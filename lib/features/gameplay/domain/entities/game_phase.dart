/// Explicit lifecycle phases for a MindGrid gameplay session.
enum GamePhase {
  /// Session created and configured, ready to start.
  ready,

  /// Initial memorization countdown showing the target colored pattern.
  memorizing,

  /// Target pattern is hidden; player is actively reconstructing the grid.
  recalling,

  /// Temporary 3-second pattern reveal triggered via Replay.
  replaying,

  /// Transient state validating answer or evaluating completion.
  evaluating,

  /// Terminal state: all cells correctly reconstructed within mistake allowance.
  completed,

  /// Terminal state: player exhausted the 3-mistake allowance.
  failed,

  /// Session paused due to app lifecycle transition (e.g., app backgrounded).
  paused;

  /// Whether the session is in a terminal end-state.
  bool get isTerminal => this == completed || this == failed;

  /// Whether the session is actively accepting user cell/color interactions.
  bool get canAcceptInput => this == recalling;

  /// Validates whether transitioning to [target] is permitted from this phase.
  bool canTransitionTo(GamePhase target) {
    if (isTerminal) return false;

    switch (this) {
      case GamePhase.ready:
        return target == GamePhase.memorizing;
      case GamePhase.memorizing:
        return target == GamePhase.recalling || target == GamePhase.paused;
      case GamePhase.recalling:
        return target == GamePhase.evaluating ||
            target == GamePhase.replaying ||
            target == GamePhase.completed ||
            target == GamePhase.failed ||
            target == GamePhase.paused;
      case GamePhase.replaying:
        return target == GamePhase.recalling || target == GamePhase.paused;
      case GamePhase.evaluating:
        return target == GamePhase.recalling ||
            target == GamePhase.completed ||
            target == GamePhase.failed;
      case GamePhase.paused:
        return target == GamePhase.memorizing ||
            target == GamePhase.recalling ||
            target == GamePhase.replaying;
      case GamePhase.completed:
      case GamePhase.failed:
        return false;
    }
  }
}
