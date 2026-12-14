import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user.dart';

class SessionService {
  const SessionService();

  static const _tokenKey = 'TOKEN';
  static const _refreshTokenKey = 'REFRESH_TOKEN';
  static const _userKey = 'USER';

  Future<void> saveSession(String token, AppUser user) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_tokenKey, token);
    await preferences.setString(_userKey, jsonEncode(user.toJson()));
    await preferences.setString('NAME', user.firstname);
    await preferences.setString('EMAIL', user.username);
    await preferences.setString('NODE', user.id);
  }

  /// 🔑 Sauvegarder le Refresh Token pour le renouvellement automatique
  Future<void> saveRefreshToken(String refreshToken) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_refreshTokenKey, refreshToken);
  }

  Future<void> saveAccessToken(String token) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_tokenKey, token);
  }

  /// 🔑 Récupérer le Refresh Token
  Future<String?> refreshToken() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_refreshTokenKey);
  }

  Future<bool> hasSession() async {
    final preferences = await SharedPreferences.getInstance();
    return (preferences.getString(_tokenKey) ?? '').isNotEmpty;
  }

  Future<String?> token() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_tokenKey);
  }

  Future<AppUser?> currentUser() async {
    final preferences = await SharedPreferences.getInstance();
    final encodedUser = preferences.getString(_userKey);
    if (encodedUser == null || encodedUser.isEmpty) return null;

    try {
      final decoded = jsonDecode(encodedUser);
      if (decoded is Map<String, dynamic>) {
        return AppUser.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
  }
}

