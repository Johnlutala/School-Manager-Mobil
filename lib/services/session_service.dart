import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';

class SessionService {
  const SessionService();

  static const _tokenKey = 'TOKEN';
  static const _userKey = 'USER';

  Future<void> saveSession(String token, AppUser user) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_tokenKey, token);
    await preferences.setString(_userKey, user.username);
    await preferences.setString('NAME', user.firstname);
    await preferences.setString('EMAIL', user.username);
    await preferences.setString('NODE', user.id);
  }

  Future<bool> hasSession() async {
    final preferences = await SharedPreferences.getInstance();
    return (preferences.getString(_tokenKey) ?? '').isNotEmpty;
  }

  Future<String?> token() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_tokenKey);
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
  }
}
