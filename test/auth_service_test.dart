import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:securetrack_app/models/user_model.dart';
import 'package:securetrack_app/services/auth_service.dart';

const _secureStorage = FlutterSecureStorage();

final _user = User(
  id: 'u1',
  name: 'Test',
  email: 'test@example.com',
  role: 'hospital',
  organization: 'City Hospital',
);

void _mockStorage({
  Map<String, Object> prefs = const {},
  Map<String, String> secure = const {},
}) {
  SharedPreferences.setMockInitialValues(prefs);
  FlutterSecureStorage.setMockInitialValues(Map.of(secure));
}

void main() {
  test('saveSession keeps the token out of shared preferences', () async {
    _mockStorage();

    await AuthService.saveSession(token: 'jwt-123', user: _user);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
    expect(await _secureStorage.read(key: 'auth_token'), 'jwt-123');
    expect(await AuthService.getToken(), 'jwt-123');
    expect(await AuthService.isLoggedIn(), isTrue);
  });

  test('getToken moves a plain-text token from older versions', () async {
    _mockStorage(prefs: {
      'auth_token': 'old-jwt',
      'user_data': jsonEncode(_user.toJson()),
    });

    expect(await AuthService.getToken(), 'old-jwt');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
    expect(await _secureStorage.read(key: 'auth_token'), 'old-jwt');
    expect(await AuthService.isLoggedIn(), isTrue);
  });

  test('logout clears the token and user', () async {
    _mockStorage();
    await AuthService.saveSession(token: 'jwt-123', user: _user);

    await AuthService.logout();

    expect(await AuthService.getToken(), isNull);
    expect(await AuthService.getUser(), isNull);
    expect(await AuthService.isLoggedIn(), isFalse);
  });

  test('token without a saved user is not a session', () async {
    // e.g. iOS reinstall: Keychain kept the token, preferences were wiped
    _mockStorage(secure: {'auth_token': 'stale-jwt'});

    expect(await AuthService.isLoggedIn(), isFalse);
  });

  test('no saved session means logged out', () async {
    _mockStorage();

    expect(await AuthService.getToken(), isNull);
    expect(await AuthService.isLoggedIn(), isFalse);
  });
}
