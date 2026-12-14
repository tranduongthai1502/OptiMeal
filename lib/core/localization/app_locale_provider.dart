import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/app_constants.dart';

const defaultAppLocale = Locale('vi', 'VN');
const englishAppLocale = Locale('en', 'US');

final appLocaleProvider =
    StateNotifierProvider<AppLocaleNotifier, Locale>((ref) {
  return AppLocaleNotifier();
});

class AppLocaleNotifier extends StateNotifier<Locale> {
  bool _hasExplicitSelection = false;

  AppLocaleNotifier() : super(defaultAppLocale) {
    _restoreSavedLocale();
  }

  Future<void> _restoreSavedLocale() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final savedLanguage = preferences.getString(AppConstants.prefKeyLocale);
      if (_hasExplicitSelection) return;
      if (savedLanguage == 'en') {
        state = englishAppLocale;
      } else if (savedLanguage == 'vi') {
        state = defaultAppLocale;
      }
    } catch (_) {
      if (!_hasExplicitSelection) state = defaultAppLocale;
    }
  }

  Future<void> setLanguage(String languageCode) async {
    _hasExplicitSelection = true;
    final locale = switch (languageCode) {
      'en' => englishAppLocale,
      _ => defaultAppLocale,
    };
    state = locale;
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(
        AppConstants.prefKeyLocale,
        locale.languageCode,
      );
    } catch (_) {
      // The in-memory locale still changes if local persistence is unavailable.
    }
  }
}
