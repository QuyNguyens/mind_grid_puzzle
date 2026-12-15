import 'dart:convert';
import '../../domain/entities/memory_session.dart';
import '../../domain/repositories/game_session_repository.dart';
import '../datasources/game_session_local_datasource.dart';
import '../models/saved_session_dto.dart';

/// Concrete repository handling safe active session persistence and recovery.
class GameSessionRepositoryImpl implements GameSessionRepository {
  GameSessionRepositoryImpl({
    required GameSessionLocalDataSource localDataSource,
  }) : _dataSource = localDataSource;

  final GameSessionLocalDataSource _dataSource;

  @override
  Future<MemorySession?> loadActiveSession() async {
    try {
      final raw = await _dataSource.getRawSession();
      if (raw == null || raw.isEmpty) return null;

      final json = jsonDecode(raw) as Map<String, dynamic>;
      final dto = SavedSessionDto.fromJson(json);
      return dto.toEntity();
    } catch (_) {
      // Purge corrupt state on deserialization failure
      await clearActiveSession();
      return null;
    }
  }

  @override
  Future<void> saveActiveSession(MemorySession session) async {
    try {
      final dto = SavedSessionDto.fromEntity(session);
      final raw = jsonEncode(dto.toJson());
      await _dataSource.saveRawSession(raw);
    } catch (_) {}
  }

  @override
  Future<void> clearActiveSession() async {
    await _dataSource.clearRawSession();
  }

  @override
  Future<void> clearActiveSessionIfMatches(String expectedSessionId) async {
    await _dataSource.clearRawSessionIfMatches(expectedSessionId);
  }
}
