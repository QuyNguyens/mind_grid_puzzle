import '../entities/memory_session.dart';

/// Contract for persisting and restoring active gameplay sessions.
abstract class GameSessionRepository {
  /// Loads and deserializes any ongoing active gameplay session.
  /// Returns null if no session is saved, or if saved session was terminal/corrupt.
  Future<MemorySession?> loadActiveSession();

  /// Persists the active session state. If session is terminal, it clears storage.
  Future<void> saveActiveSession(MemorySession session);

  /// Clears any saved session from local storage.
  Future<void> clearActiveSession();

  /// Clears the active session from local storage only if the saved session ID
  /// strictly matches [expectedSessionId].
  Future<void> clearActiveSessionIfMatches(String expectedSessionId);
}
