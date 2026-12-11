import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Sauvegarde locale de la partie en cours (SharedPreferences / localStorage Web)
/// pour reprendre après une fermeture accidentelle de l'onglet ou de l'app.
class RaceSaveService {
  static const String _storageKey = 'heat_saved_race_v1';

  static Future<void> saveRace(Map<String, dynamic> state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(state));
  }

  static Future<Map<String, dynamic>?> loadSavedRace() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Ignore corrupted data
    }
    return null;
  }

  static Future<bool> hasSavedRace() async {
    final data = await loadSavedRace();
    return data != null;
  }

  static Future<void> clearSavedRace() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }
}
