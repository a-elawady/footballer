import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static const _formationsKey = 'saved_formations';

  Future<void> saveFormation(
    String name,
    String formation,
    String mentality,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final values = prefs.getStringList(_formationsKey) ?? <String>[];
    values.add('$name|$formation|$mentality');
    await prefs.setStringList(_formationsKey, values);
  }

  Future<List<String>> savedFormations() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_formationsKey) ?? <String>[];
  }

  Future<void> setString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }
}
