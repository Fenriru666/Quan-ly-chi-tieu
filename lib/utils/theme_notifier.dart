import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeNotifier extends ChangeNotifier {
  static const _prefKey = 'darkMode';
  bool _isDark = false;
  bool get isDark => _isDark;

  ThemeNotifier() {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    final sp = await SharedPreferences.getInstance();
    _isDark = sp.getBool(_prefKey) ?? false;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    _isDark = value;
    final sp = await SharedPreferences.getInstance();
    await sp.setBool(_prefKey, value);
    notifyListeners();
  }

  ThemeMode get currentMode => _isDark ? ThemeMode.dark : ThemeMode.light;
}
