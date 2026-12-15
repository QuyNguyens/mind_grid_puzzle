import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';

/// Contract for accessing raw active session data in local storage.
abstract class GameSessionLocalDataSource {
  Future<String?> getRawSession();
  Future<bool> saveRawSession(String jsonString);
  Future<bool> clearRawSession();

  /// Atomically clears the raw session from local storage only if the stored session ID
  /// strictly matches [expectedSessionId].
  Future<bool> clearRawSessionIfMatches(String expectedSessionId);
}

/// SharedPreferences implementation of GameSessionLocalDataSource with FIFO write queue.
class GameSessionLocalDataSourceImpl implements GameSessionLocalDataSource {
  GameSessionLocalDataSourceImpl({SharedPreferences? preferences})
      : _prefs = preferences;

  final SharedPreferences? _prefs;
  Future<dynamic> _writeQueue = Future.value();

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  @override
  Future<String?> getRawSession() async {
    await _writeQueue;
    final prefs = await _getPrefs();
    return prefs.getString(AppConstants.keyActiveGameSession);
  }

  @override
  Future<bool> saveRawSession(String jsonString) {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        result = await prefs.setString(AppConstants.keyActiveGameSession, jsonString);
      } catch (_) {
        result = false;
      }
    }).catchError((_) {
      result = false;
    });
    return _writeQueue.then((_) => result);
  }

  @override
  Future<bool> clearRawSession() {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        result = await prefs.remove(AppConstants.keyActiveGameSession);
      } catch (_) {
        result = false;
      }
    }).catchError((_) {
      result = false;
    });
    return _writeQueue.then((_) => result);
  }

  @override
  Future<bool> clearRawSessionIfMatches(String expectedSessionId) {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        final raw = prefs.getString(AppConstants.keyActiveGameSession);
        if (raw != null && raw.isNotEmpty) {
          final json = jsonDecode(raw) as Map<String, dynamic>;
          final savedSessionId = json['session_id'] as String?;
          if (savedSessionId == expectedSessionId) {
            result = await prefs.remove(AppConstants.keyActiveGameSession);
          } else {
            // A newer active session was already persisted; do not delete!
            result = true;
          }
        } else {
          // Already cleared
          result = true;
        }
      } catch (_) {
        result = false;
      }
    }).catchError((_) {
      result = false;
    });
    return _writeQueue.then((_) => result);
  }
}
