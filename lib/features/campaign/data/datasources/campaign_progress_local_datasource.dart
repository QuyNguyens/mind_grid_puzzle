import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/app_constants.dart';

/// Contract for accessing raw campaign progress in local storage.
abstract class CampaignProgressLocalDataSource {
  Future<String?> getRawProgress();
  Future<bool> saveRawProgress(String rawJson);
  Future<bool> clearRawProgress();
}

/// SharedPreferences implementation using a FIFO queue to prevent concurrent write race conditions.
class CampaignProgressLocalDataSourceImpl
    implements CampaignProgressLocalDataSource {
  CampaignProgressLocalDataSourceImpl({SharedPreferences? preferences})
      : _prefs = preferences;

  final SharedPreferences? _prefs;
  Future<dynamic> _writeQueue = Future.value();

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ?? await SharedPreferences.getInstance();
  }

  @override
  Future<String?> getRawProgress() async {
    await _writeQueue;
    final prefs = await _getPrefs();
    return prefs.getString(AppConstants.keyCampaignProgress);
  }

  @override
  Future<bool> saveRawProgress(String rawJson) {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        result = await prefs.setString(AppConstants.keyCampaignProgress, rawJson);
      } catch (_) {
        result = false;
      }
    }).catchError((_) {
      result = false;
    });
    return _writeQueue.then((_) => result);
  }

  @override
  Future<bool> clearRawProgress() {
    var result = false;
    _writeQueue = _writeQueue.then((_) async {
      try {
        final prefs = await _getPrefs();
        result = await prefs.remove(AppConstants.keyCampaignProgress);
      } catch (_) {
        result = false;
      }
    }).catchError((_) {
      result = false;
    });
    return _writeQueue.then((_) => result);
  }
}
