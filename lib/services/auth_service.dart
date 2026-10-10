import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:developer' as developer;
import '../models/user_model.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  // Token lives in the Android Keystore / iOS Keychain; the user profile
  // stays in shared preferences
  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  // Save login session
  static Future<void> saveSession({
    required String token,
    required User user,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await _secureStorage.write(key: _tokenKey, value: token);
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
  }

  // Get saved token
  static Future<String?> getToken() async {
    try {
      final token = await _secureStorage.read(key: _tokenKey);
      if (token != null) return token;

      // Move a token saved in plain text by older app versions
      final prefs = await SharedPreferences.getInstance();
      final legacyToken = prefs.getString(_tokenKey);
      if (legacyToken != null) {
        await _secureStorage.write(key: _tokenKey, value: legacyToken);
        await prefs.remove(_tokenKey);
      }
      return legacyToken;
    } catch (e) {
      // Unreadable secure storage: treat as logged out
      developer.log('Could not read saved token',
          name: 'AuthService', error: e);
      return null;
    }
  }

  // Get saved user
  static Future<User?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString(_userKey);
    if (userJson != null) {
      return User.fromJson(jsonDecode(userJson));
    }
    return null;
  }

  // Check if user is logged in
  static Future<bool> isLoggedIn() async {
    // The iOS Keychain survives an app reinstall but shared preferences
    // don't, so a token without a saved user is a stale session
    final user = await getUser();
    if (user == null) return false;

    final token = await getToken();
    return token != null;
  }

  // Logout
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await _secureStorage.delete(key: _tokenKey);
    await prefs.remove(_tokenKey); // legacy plain-text copy, if any
    await prefs.remove(_userKey);
  }
}
