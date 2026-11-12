import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/user.dart';
import '../service/session_service.dart';

class AuthenticationException implements Exception {
  const AuthenticationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AuthenticationApi {
  const AuthenticationApi(
      {SessionService sessionService = const SessionService()})
      : _sessionService = sessionService;

  final SessionService _sessionService;

  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final response = await http
        .post(
          ApiConfig.loginUri(),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'username': username, 'password': password}),
        )
        .timeout(const Duration(seconds: 20));

    final body = _decode(response.body);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AuthenticationException(_message(body, response.statusCode));
    }

    final payload = body['data'] is Map<String, dynamic>
        ? body['data'] as Map<String, dynamic>
        : body;
    final token = payload['token']?.toString();
    final userJson = payload['user'];

    if (token == null || token.isEmpty || userJson is! Map<String, dynamic>) {
      throw const AuthenticationException(
        'Réponse API invalide: token ou utilisateur absent.',
      );
    }

    final user = AppUser.fromJson(userJson);
    await _sessionService.saveSession(token, user);
    return user;
  }

  Map<String, dynamic> _decode(String content) {
    if (content.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(content);
    return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  }

  String _message(Map<String, dynamic> body, int statusCode) {
    final message = body['message'] ?? body['error'];
    if (message is String && message.trim().isNotEmpty) return message;
    if (statusCode == 401) return 'Identifiants invalides.';
    if (statusCode == 400) return 'Vérifiez les informations saisies.';
    return 'Impossible de contacter le serveur.';
  }
}
