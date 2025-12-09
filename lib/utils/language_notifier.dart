import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageNotifier extends ChangeNotifier {
  static const _prefKey = 'language_code';
  Locale _locale = const Locale('vi'); // Default to Vietnamese

  Locale get locale => _locale;

  LanguageNotifier() {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    final sp = await SharedPreferences.getInstance();
    final code = sp.getString(_prefKey);
    if (code != null) {
      _locale = Locale(code);
      notifyListeners();
    }
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    _locale = locale;
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_prefKey, locale.languageCode);
    notifyListeners();
  }
}
