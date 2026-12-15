import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';

/// Provider for pre-initialized SharedPreferences instance.
/// Overridden in ProviderScope in main.dart.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden in ProviderScope');
});

/// Riverpod 3 Notifier managing application locale with persistence and device fallback.
class LocaleNotifier extends Notifier<Locale> {
  static const List<String> supportedLanguageCodes = ['en', 'vi'];

  SharedPreferences? _getPrefs() {
    try {
      return ref.read(sharedPreferencesProvider);
    } catch (_) {
      return null;
    }
  }

  @override
  Locale build() {
    final prefs = _getPrefs();
    final savedCode = prefs?.getString(AppConstants.keyUserLocale);

    if (savedCode != null && supportedLanguageCodes.contains(savedCode)) {
      return Locale(savedCode);
    }

    // Fall back to device locale
    final deviceLocale = PlatformDispatcher.instance.locale;
    if (deviceLocale.languageCode == 'vi') {
      return const Locale('vi');
    }

    // Default to English for unsupported locales
    return const Locale('en');
  }

  /// Sets the application locale manually and persists the preference.
  Future<void> setLocale(Locale locale) async {
    final code = locale.languageCode;
    if (!supportedLanguageCodes.contains(code)) return;

    state = Locale(code);

    try {
      final prefs = _getPrefs() ?? await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.keyUserLocale, code);
    } catch (_) {}
  }

  /// Clears user preference and restores device/default locale resolution.
  Future<void> clearPreference() async {
    try {
      final prefs = _getPrefs() ?? await SharedPreferences.getInstance();
      await prefs.remove(AppConstants.keyUserLocale);
    } catch (_) {}

    final deviceLocale = PlatformDispatcher.instance.locale;
    state = deviceLocale.languageCode == 'vi'
        ? const Locale('vi')
        : const Locale('en');
  }
}

/// Provider exposing the active Locale and its manager.
final localeNotifierProvider =
    NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);
