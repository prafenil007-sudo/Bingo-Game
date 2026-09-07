import 'package:shared_preferences/shared_preferences.dart';

class PlayerProfile {
  static const String _nameKey =
      'player_name';

  static const String _ageKey =
      'player_age';

  static const String _genderKey =
      'player_gender';

  static const String _profileCreatedKey =
      'profile_created';

  static Future<void> saveProfile({
    required String name,
    required int age,
    String? gender,
  }) async {
    final prefs =
        await SharedPreferences.getInstance();

    await prefs.setString(
      _nameKey,
      name,
    );

    await prefs.setInt(
      _ageKey,
      age,
    );

    if (gender != null) {
      await prefs.setString(
        _genderKey,
        gender,
      );
    }

    await prefs.setBool(
      _profileCreatedKey,
      true,
    );
  }

  static Future<bool> profileExists() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getBool(
          _profileCreatedKey,
        ) ??
        false;
  }

  static Future<String> getName() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getString(
          _nameKey,
        ) ??
        'Player';
  }

  static Future<int> getAge() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getInt(
          _ageKey,
        ) ??
        0;
  }

  static Future<String> getGender() async {
    final prefs =
        await SharedPreferences.getInstance();

    return prefs.getString(
          _genderKey,
        ) ??
        '';
  }
}