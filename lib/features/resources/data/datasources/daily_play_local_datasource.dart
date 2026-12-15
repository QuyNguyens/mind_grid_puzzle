import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';

/// Contract for accessing daily play state and deducted session IDs in local storage.
abstract class DailyPlayLocalDataSource {
  Future<String?> getRawDailyPlayState();
  Future<bool> saveRawDailyPlayState(String jsonString);
  Future<List<String>> getDeductedSessionIds();
  Future<bool> recordDeductedSessionId(String sessionId);
}

/// SharedPreferences implementation of DailyPlayLocalDataSource with FIFO write queue.
class DailyPlayLocalDataSourceImpl implements DailyPlayLocalDataSource {
  DailyPlayLocalDataSourceImpl({SharedPreferences? preferences})
      : _prefs = preferences;

  final SharedPreferences? _prefs;
  Future<dynamic> _writeQueue = Future.value();

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  @override
  Future<String?> getRawDailyPlayState() async {
    await _writeQueue;
    final prefs = await _getPrefs();
    return prefs.getString(AppConstants.keyDailyPlayState);
  }

  @override
  Future<bool> saveRawDailyPlayState(String jsonString) {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        result = await prefs.setString(
          AppConstants.keyDailyPlayState,
          jsonString,
        );
      } catch (_) {
        result = false;
      }
    }).catchError((_) {
      result = false;
    });
    return _writeQueue.then((_) => result);
  }

  @override
  Future<List<String>> getDeductedSessionIds() async {
    await _writeQueue;
    final prefs = await _getPrefs();
    return prefs.getStringList(AppConstants.keyDeductedAttemptSessionIds) ?? [];
  }

  @override
  Future<bool> recordDeductedSessionId(String sessionId) {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        final current =
            prefs.getStringList(AppConstants.keyDeductedAttemptSessionIds) ?? [];
        if (!current.contains(sessionId)) {
          final updated = List<String>.from(current)..add(sessionId);
          // Keep at most 200 recent session IDs to avoid unbounded growth
          if (updated.length > 200) {
            updated.removeRange(0, updated.length - 200);
          }
          result = await prefs.setStringList(
            AppConstants.keyDeductedAttemptSessionIds,
            updated,
          );
        } else {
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
