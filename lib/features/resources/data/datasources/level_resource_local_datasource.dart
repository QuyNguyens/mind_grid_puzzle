import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';

/// Contract for accessing per-level resource state in local storage.
abstract class LevelResourceLocalDataSource {
  Future<String?> getRawLevelResource(String levelId);
  Future<bool> saveRawLevelResource(String levelId, String jsonString);
}

/// SharedPreferences implementation of LevelResourceLocalDataSource with FIFO write queue.
class LevelResourceLocalDataSourceImpl implements LevelResourceLocalDataSource {
  LevelResourceLocalDataSourceImpl({SharedPreferences? preferences})
      : _prefs = preferences;

  final SharedPreferences? _prefs;
  Future<dynamic> _writeQueue = Future.value();

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  String _keyFor(String levelId) =>
      '${AppConstants.keyLevelResourcesPrefix}$levelId';

  @override
  Future<String?> getRawLevelResource(String levelId) async {
    await _writeQueue;
    final prefs = await _getPrefs();
    return prefs.getString(_keyFor(levelId));
  }

  @override
  Future<bool> saveRawLevelResource(String levelId, String jsonString) {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        result = await prefs.setString(_keyFor(levelId), jsonString);
      } catch (_) {
        result = false;
      }
    }).catchError((_) {
      result = false;
    });
    return _writeQueue.then((_) => result);
  }
}
