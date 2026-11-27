
import 'dart:convert';

import 'package:flutter/foundation.dart';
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
  const AuthenticationApi({
    SessionService sessionService = const SessionService(),
  }) : _sessionService = sessionService;

  final SessionService _sessionService;

  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    final uri = ApiConfig.loginUri();

    final headers = const {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };

    final requestBody = {
      'username': username,
      'password': password,
    };

    // REQUÊTE ENVOYÉE
    debugPrint('');
    debugPrint('╔══════════════════════════════════════');
    debugPrint('║ AUTHENTICATION API - LOGIN');
    debugPrint('╠══════════════════════════════════════');
    debugPrint('║ METHOD  : POST');
    debugPrint('║ URL     : $uri');
    debugPrint('║ HEADERS : ${jsonEncode(headers)}');
    debugPrint('║ BODY    : ${jsonEncode({
      'username': username,
      'password': '********',
    })}');
    debugPrint('╚══════════════════════════════════════');

    try {
      final response = await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode(requestBody),
          )
          .timeout(const Duration(seconds: 20));

      // RÉPONSE REÇUE
      debugPrint('');
      debugPrint('╔══════════════════════════════════════');
      debugPrint('║ AUTHENTICATION API - RESPONSE');
      debugPrint('╠══════════════════════════════════════');
      debugPrint('║ STATUS CODE : ${response.statusCode}');
      debugPrint('║ URL          : ${response.request?.url}');
      debugPrint('║ HEADERS      : ${response.headers}');
      debugPrint('║ BODY         : ${response.body}');
      debugPrint('╚══════════════════════════════════════');

      final body = _decode(response.body);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AuthenticationException(
          _message(body, response.statusCode),
        );
      }

      // ✨ NOUVEAU FORMAT: {success: true, data: {tokens: {...}, user: {...}}}
      final data = body['data'] is Map<String, dynamic>
          ? body['data'] as Map<String, dynamic>
          : body;

      // Récupérer les tokens (accessToken + refreshToken)
      final tokens = data['tokens'] is Map<String, dynamic>
          ? data['tokens'] as Map<String, dynamic>
          : {};

      final accessToken = tokens['accessToken']?.toString() ?? '';
      final refreshToken = tokens['refreshToken']?.toString() ?? '';

      // Récupérer l'utilisateur
      final userJson = data['user'];

      if (accessToken.isEmpty ||
          refreshToken.isEmpty ||
          userJson is! Map<String, dynamic>) {
        throw const AuthenticationException(
          'Réponse API invalide: tokens ou utilisateur absent.',
        );
      }

      final user = AppUser.fromJson(userJson);

      // Sauvegarder la session avec les tokens JWT
      await _sessionService.saveSession(accessToken, user);

      // 🔑 Sauvegarder aussi le refreshToken pour le renouvellement
      await _sessionService.saveRefreshToken(refreshToken);

      debugPrint('║ SESSION : Utilisateur connecté et session JWT enregistrée.');
      debugPrint('║ ACCESS TOKEN EXPIRES IN: ${tokens['expiresIn']} secondes');

      return user;
    } catch (e, stackTrace) {
      debugPrint('');
      debugPrint('╔══════════════════════════════════════');
      debugPrint('║ AUTHENTICATION API - ERROR');
      debugPrint('╠══════════════════════════════════════');
      debugPrint('║ ERROR : $e');
      debugPrint('║ STACK TRACE : $stackTrace');
      debugPrint('╚══════════════════════════════════════');

      rethrow;
    }
  }

  Map<String, dynamic> _decode(String content) {
    if (content.isEmpty) return <String, dynamic>{};

    try {
      final decoded = jsonDecode(content);
      return decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{};
    } catch (_) {
      throw const AuthenticationException(
        'Le serveur a retourné une réponse JSON invalide.',
      );
    }
  }

  String _message(Map<String, dynamic> body, int statusCode) {
    final message = body['message'] ?? body['error'];

    if (message is String && message.trim().isNotEmpty) {
      return message;
    }

    if (statusCode == 401) return 'Identifiants invalides.';
    if (statusCode == 400) return 'Vérifiez les informations saisies.';
    if (statusCode == 404) return 'Route API introuvable (404).';
    if (statusCode >= 500) return 'Erreur interne du serveur ($statusCode).';

    return 'Impossible de contacter le serveur.';
  }
}

