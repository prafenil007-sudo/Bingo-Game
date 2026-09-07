import 'package:shared_preferences/shared_preferences.dart';

import '../services/audio_service.dart';

class AppSettings {
  static const String _soundKey =
      'sound_effects_enabled';

  static const String _vibrationKey =
      'vibration_enabled';

  static bool soundEnabled = true;
  static bool vibrationEnabled = true;

  static Future<void> load() async {
    final prefs =
        await SharedPreferences.getInstance();

    soundEnabled =
        prefs.getBool(_soundKey) ?? true;

    vibrationEnabled =
        prefs.getBool(_vibrationKey) ?? true;
  }

  static Future<void> setSound(
    bool value,
  ) async {
    soundEnabled = value;

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      _soundKey,
      value,
    );
  }

  static Future<void> setVibration(
    bool value,
  ) async {
    vibrationEnabled = value;

    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setBool(
      _vibrationKey,
      value,
    );
  }
}

void playTouchSound() {
  if (AppSettings.soundEnabled) {
    AudioService.playTap();
  }
}