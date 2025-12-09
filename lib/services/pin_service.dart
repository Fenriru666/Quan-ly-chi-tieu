import 'package:shared_preferences/shared_preferences.dart';

class PinService {
  static const String _pinKeyPrefix = 'app_pin_';

  String _getKey(String userId) => '$_pinKeyPrefix$userId';

  Future<bool> isPinSet(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_getKey(userId));
  }

  Future<bool> verifyPin(String userId, String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final storedPin = prefs.getString(_getKey(userId));
    return storedPin == pin;
  }

  Future<void> setPin(String userId, String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_getKey(userId), pin);
  }

  Future<void> removePin(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_getKey(userId));
  }
}
