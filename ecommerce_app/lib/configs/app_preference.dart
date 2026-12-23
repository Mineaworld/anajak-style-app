import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreference {
  static late SharedPreferences prefs;

  static Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
  }

  static Future<void> setToken(String token) async {
    await prefs.setString('token', token);
  }

  static String? getToken() {
    final String? token = prefs.getString('token');
    return token;
  }

  static Future<void> setUserProfile(Map<String, dynamic> profile) async {
    await prefs.setString('user_profile', jsonEncode(profile));
  }

  static Map<String, dynamic>? getUserProfile() {
    final raw = prefs.getString('user_profile');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  static Future<void> clearToken() async {
    await prefs.remove('token');
    await prefs.remove('user_profile');
  }
}
