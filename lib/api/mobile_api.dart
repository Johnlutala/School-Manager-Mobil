import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../service/session_service.dart';

class MobileApiException implements Exception {
  const MobileApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class MobileApi {
  MobileApi({
    SessionService sessionService = const SessionService(),
    http.Client? client,
  })  : _sessionService = sessionService,
        _client = client ?? _sharedClient;

  static final http.Client _sharedClient = http.Client();
  static Future<String>? _refreshInProgress;
  static String? _refreshInProgressToken;

  final SessionService _sessionService;
  final http.Client _client;

  /// Adresse configurée dans ApiConfig.
  String get baseUrl => ApiConfig.baseUrl;

  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String?> queryParameters = const {},
  }) {
    return _send(
      'GET',
      endpoint,
      queryParameters: queryParameters,
    );
  }

  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic> body = const {},
  }) {
    return _send(
      'POST',
      endpoint,
      body: body,
    );
  }

  Future<Map<String, dynamic>> patch(
    String endpoint, {
    required Map<String, dynamic> body,
  }) {
    return _send(
      'PATCH',
      endpoint,
      body: body,
    );
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String endpoint, {
    Map<String, String?> queryParameters = const {},
    Map<String, dynamic>? body,
    bool isRetry = false,
  }) async {
    final stopwatch = Stopwatch()..start();

    try {
      var token = await _sessionService.token();

      if (token == null || token.isEmpty) {
        token = await _renewAccessToken(token);
      }

      final uri = _uri(endpoint, queryParameters);

      final request = http.Request(method, uri)
        ..headers.addAll({
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        });

      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }

      // =====================================================
      // CONFIGURATION ET REQUÊTE ENVOYÉE
      // =====================================================

      debugPrint('');
      debugPrint('╔══════════════════════════════════════════════════');
      debugPrint('║ MOBILE API - REQUEST');
      debugPrint('╠══════════════════════════════════════════════════');
      debugPrint('║ BASE URL     : $baseUrl');
      debugPrint('║ ENDPOINT     : $endpoint');
      debugPrint('║ FULL URL     : $uri');
      debugPrint('║ METHOD       : $method');
      debugPrint('║ HEADERS      : ${{
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
        'Authorization': 'Bearer ********',
      }}');
      final privateMessage =
          endpoint.startsWith('/rest/v1/mobile/parent/messages') ||
              endpoint.startsWith('/rest/v1/mobile/messagerie') ||
              endpoint.startsWith('/rest/v1/mobile/parent/enfants/') ||
              endpoint.startsWith('/rest/v1/parent/presences');
      debugPrint(
        '║ BODY         : ${privateMessage ? '[masqué]' : body == null ? 'Aucun' : jsonEncode(body)}',
      );
      debugPrint('╚══════════════════════════════════════════════════');

      // =====================================================
      // ENVOI DE LA REQUÊTE
      // =====================================================

      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));

      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 20));

      stopwatch.stop();

      // =====================================================
      // RÉPONSE REÇUE
      // =====================================================

      debugPrint('');
      debugPrint('╔══════════════════════════════════════════════════');
      debugPrint('║ MOBILE API - RESPONSE');
      debugPrint('╠══════════════════════════════════════════════════');
      debugPrint('║ BASE URL     : $baseUrl');
      debugPrint('║ METHOD       : $method');
      debugPrint('║ URL          : ${response.request?.url ?? uri}');
      debugPrint('║ STATUS CODE  : ${response.statusCode}');
      debugPrint('║ DURATION     : ${stopwatch.elapsedMilliseconds} ms');
      debugPrint('║ HEADERS      : ${response.headers}');
      debugPrint(
          '║ BODY         : ${privateMessage ? '[masqué]' : response.body}');
      debugPrint('╚══════════════════════════════════════════════════');

      // GESTION DE L'EXPIRATION DU TOKEN (401)
      if (response.statusCode == 401 && !isRetry) {
        await _renewAccessToken(token);
        return await _send(
          method,
          endpoint,
          queryParameters: queryParameters,
          body: body,
          isRetry: true,
        );
      }

      // DÉCODAGE JSON
      final dynamic decoded;

      try {
        decoded = response.body.isEmpty ? null : jsonDecode(response.body);
      } on FormatException {
        throw const MobileApiException(
          'La réponse du serveur est invalide.',
        );
      }

      // DEBUG - RÉPONSE MESSAGERIE PARENT
      if (privateMessage && decoded is Map<String, dynamic>) {
        debugPrint('PARENT API CODE : ${decoded['code']}');
        debugPrint('PARENT API MESSAGE : ${decoded['message']}');
        debugPrint('PARENT API DATA TYPE : ${decoded['data'].runtimeType}');
      }

      // =====================================================
      // GESTION DES ERREURS HTTP
      // =====================================================
      if (decoded is! Map<String, dynamic>) {
        throw const MobileApiException(
          'Le format de la réponse du serveur est invalide.',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['code']?.toString() == '1') {
        throw MobileApiException(
          decoded['message']?.toString() ??
              'Impossible de charger les données (${response.statusCode}).',
        );
      }

      // RÉCUPÉRATION DES DONNÉES
      final dynamic data = decoded['data'];

      debugPrint('MOBILE API : Type des données : ${data.runtimeType}');

      if (data is Map<String, dynamic>) {
        debugPrint('MOBILE API : Requête exécutée avec succès.');
        return data;
      }

      // Cas où l'API retourne directement une liste
      if (data is List) {
        debugPrint('MOBILE API : Liste de données récupérée.');

        return {
          'data': data,
        };
      }

      throw const MobileApiException(
        'La réponse du serveur ne contient pas de données valides.',
      );
    } on TimeoutException {
      stopwatch.stop();

      debugPrint('');
      debugPrint('╔══════════════════════════════════════════════════');
      debugPrint('║ MOBILE API - TIMEOUT');
      debugPrint('╠══════════════════════════════════════════════════');
      debugPrint('║ BASE URL : $baseUrl');
      debugPrint('║ ENDPOINT : $endpoint');
      debugPrint('║ METHOD   : $method');
      debugPrint('║ DURATION : ${stopwatch.elapsedMilliseconds} ms');
      debugPrint('║ ERROR    : Délai de réponse dépassé.');
      debugPrint('╚══════════════════════════════════════════════════');

      throw const MobileApiException(
        'Le serveur met trop de temps à répondre. Réessayez.',
      );
    } on http.ClientException catch (e) {
      stopwatch.stop();

      debugPrint('');
      debugPrint('╔══════════════════════════════════════════════════');
      debugPrint('║ MOBILE API - CONNECTION ERROR');
      debugPrint('╠══════════════════════════════════════════════════');
      debugPrint('║ BASE URL : $baseUrl');
      debugPrint('║ ENDPOINT : $endpoint');
      debugPrint('║ METHOD   : $method');
      debugPrint('║ ERROR    : $e');
      debugPrint('╚══════════════════════════════════════════════════');

      throw const MobileApiException(
        'Impossible de joindre le serveur. Vérifiez votre connexion.',
      );
    } catch (e, stackTrace) {
      stopwatch.stop();

      debugPrint('');
      debugPrint('╔══════════════════════════════════════════════════');
      debugPrint('║ MOBILE API - ERROR');
      debugPrint('╠══════════════════════════════════════════════════');
      debugPrint('║ BASE URL : $baseUrl');
      debugPrint('║ ENDPOINT : $endpoint');
      debugPrint('║ METHOD   : $method');
      debugPrint('║ ERROR    : $e');
      debugPrint('║ STACK    : $stackTrace');
      debugPrint('╚══════════════════════════════════════════════════');

      rethrow;
    }
  }

  Future<String> _renewAccessToken(String? previousToken) async {
    final refreshToken = await _sessionService.refreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const MobileApiException(
        'Votre session a expiré. Veuillez vous reconnecter.',
      );
    }

    final currentToken = await _sessionService.token();
    if (currentToken != null &&
        currentToken.isNotEmpty &&
        currentToken != previousToken) {
      return currentToken;
    }

    final pending = _refreshInProgress;
    if (pending != null && _refreshInProgressToken == refreshToken) {
      return pending;
    }

    final future = _performRefresh(refreshToken, currentToken);
    _refreshInProgress = future;
    _refreshInProgressToken = refreshToken;
    try {
      return await future;
    } finally {
      if (identical(_refreshInProgress, future)) {
        _refreshInProgress = null;
        _refreshInProgressToken = null;
      }
    }
  }

  Future<String> _performRefresh(
    String refreshToken,
    String? previousToken,
  ) async {
    final request = http.Request('POST', _uri('/v1/auth/refresh', const {}))
      ..headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      })
      ..body = jsonEncode({'refreshToken': refreshToken});
    final streamed =
        await _client.send(request).timeout(const Duration(seconds: 20));
    final response = await http.Response.fromStream(streamed)
        .timeout(const Duration(seconds: 20));
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const MobileApiException(
        'Votre session a expiré. Veuillez vous reconnecter.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw MobileApiException(
        'Impossible de renouveler la session (${response.statusCode}). Réessayez.',
      );
    }
    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const MobileApiException('Réponse de renouvellement invalide.');
    }
    if (decoded is! Map || decoded['data'] is! Map) {
      throw const MobileApiException('Réponse de renouvellement invalide.');
    }
    final data = decoded['data'] as Map;
    final tokens = data['tokens'] is Map ? data['tokens'] as Map : data;
    final accessToken = tokens['accessToken'];
    final newRefreshToken = tokens['refreshToken'];
    if (accessToken is! String ||
        accessToken.isEmpty ||
        (newRefreshToken != null &&
            (newRefreshToken is! String || newRefreshToken.isEmpty))) {
      throw const MobileApiException('Réponse de renouvellement invalide.');
    }
    if (await _sessionService.refreshToken() != refreshToken) {
      throw const MobileApiException(
          'La session a changé. Veuillez réessayer.');
    }
    final currentToken = await _sessionService.token();
    if (currentToken != previousToken &&
        currentToken != null &&
        currentToken.isNotEmpty) {
      return currentToken;
    }
    await _sessionService.saveAccessToken(accessToken);
    if (newRefreshToken is String) {
      await _sessionService.saveRefreshToken(newRefreshToken);
    }
    return accessToken;
  }

  // =====================================================
  // CONSTRUCTION DE L'URL
  // =====================================================

  Uri _uri(
    String endpoint,
    Map<String, String?> queryParameters,
  ) {
    final normalizedBaseUrl = baseUrl.replaceFirst(RegExp(r'/+$'), '');

    final path = endpoint.replaceFirst(
      RegExp(r'^/+'),
      '',
    );

    final uri = Uri.parse('$normalizedBaseUrl/$path');

    final parameters = Map<String, String>.fromEntries(
      queryParameters.entries
          .where(
            (entry) => entry.value != null && entry.value!.isNotEmpty,
          )
          .map(
            (entry) => MapEntry(entry.key, entry.value!),
          ),
    );

    return parameters.isEmpty ? uri : uri.replace(queryParameters: parameters);
  }

  // =====================================================
  // ESPACE COMMUN
  // =====================================================

  Future<Map<String, dynamic>> me() => get('/rest/v1/mobile/me');

  // =====================================================
  // ESPACE ÉLÈVE
  // =====================================================

  Future<Map<String, dynamic>> studentSchedule() =>
      get('/rest/v1/mobile/eleve/emploi-du-temps');

  Future<Map<String, dynamic>> studentProfile() =>
      get('/rest/v1/mobile/eleve/profil');

  Future<Map<String, dynamic>> studentPresences() => studentProfile();

  // =====================================================
  // ESPACE PARENT
  // =====================================================
  Future<Map<String, dynamic>> parentChildren() =>
      get('/rest/v1/mobile/parent/enfants');

  Future<Map<String, dynamic>> parentProfile() =>
      get('/rest/v1/mobile/parent/profil');

  Future<Map<String, dynamic>> parentChild(int id) =>
      get('/rest/v1/mobile/parent/enfants/$id');

  Future<Map<String, dynamic>> parentPresenceReport({
    required DateTime from,
    required DateTime to,
  }) =>
      get('/rest/v1/parent/presences', queryParameters: {
        'from': from.toIso8601String().substring(0, 10),
        'to': to.toIso8601String().substring(0, 10),
      });

  Future<Map<String, dynamic>> parentMessageSchools() =>
      get('/rest/v1/mobile/parent/messages');

  Future<Map<String, dynamic>> parentMessages(int schoolId) =>
      get('/rest/v1/mobile/parent/messages/$schoolId');

  Future<Map<String, dynamic>> sendParentMessage(
          int schoolId, String content) =>
      post('/rest/v1/mobile/parent/messages/$schoolId',
          body: {'contenu': content});

  Future<Map<String, dynamic>> parentPresences() => parentProfile();

  Future<Map<String, dynamic>> parentUnreadMessages() =>
      get('/rest/v1/mobile/parent/messages/non-lus');

  Future<Map<String, dynamic>> schoolMessageSchools() =>
      get('/rest/v1/mobile/messagerie/ecoles');

  Future<Map<String, dynamic>> schoolMessages(int schoolId) =>
      get('/rest/v1/mobile/messagerie/ecoles/$schoolId');

  Future<Map<String, dynamic>> sendSchoolMessage(
          int schoolId, String content) =>
      post('/rest/v1/mobile/messagerie/ecoles/$schoolId',
          body: {'contenu': content});

  Future<Map<String, dynamic>> schoolUnreadMessages() =>
      get('/rest/v1/mobile/messagerie/non-lus');

  Future<Map<String, dynamic>> messageConversations() =>
      get('/rest/v1/mobile/messagerie/conversations');

  Future<Map<String, dynamic>> signalMessagingPresence() =>
      post('/rest/v1/mobile/messagerie/presence');

  Future<Map<String, dynamic>> messageConversation(
          String type, int personId, int schoolId) =>
      get('/rest/v1/mobile/messagerie/conversations/$type/$personId/$schoolId');

  Future<Map<String, dynamic>> sendConversationMessage(
          String type, int personId, int schoolId, String content) =>
      post('/rest/v1/mobile/messagerie/conversations/$type/$personId/$schoolId',
          body: {'contenu': content});

  // =====================================================
  // ESPACE PROFESSEUR
  // =====================================================

  Future<Map<String, dynamic>> teacherDashboard() =>
      get('/rest/v1/mobile/professeur/tableau-de-bord');

  Future<Map<String, dynamic>> teacherGrades({
    int limit = 100,
  }) =>
      get(
        '/rest/v1/mobile/professeur/cotations',
        queryParameters: {
          'limit': '$limit',
        },
      );

  Future<Map<String, dynamic>> saveTeacherGrades({
    required int courseId,
    required Map<String, dynamic> grades,
    String action = 'enregistrer',
    String mode = 'noter',
  }) =>
      post(
        '/rest/v1/mobile/professeur/cotations',
        body: {
          'coursId': courseId,
          'action': action,
          'mode': mode,
          'notes': grades,
        },
      );

  Future<Map<String, dynamic>> teacherPreparations() =>
      get('/rest/v1/mobile/professeur/preparations');

  Future<Map<String, dynamic>> createTeacherPreparation(
    Map<String, dynamic> preparation,
  ) =>
      post(
        '/rest/v1/mobile/professeur/preparations',
        body: preparation,
      );

  Future<Map<String, dynamic>> updateTeacherPreparation(
    int id,
    Map<String, dynamic> preparation,
  ) =>
      patch(
        '/rest/v1/mobile/professeur/preparations/$id',
        body: preparation,
      );

  Future<Map<String, dynamic>> submitTeacherPreparation(
    int id,
  ) =>
      post(
        '/rest/v1/mobile/professeur/preparations/$id/soumettre',
      );

  Future<Map<String, dynamic>> teacherGradePeriods(
    int courseId,
  ) =>
      get(
        '/rest/v1/mobile/professeur/cotations/periodes',
        queryParameters: {
          'coursId': '$courseId',
        },
      );

  /// Récupérer tous les messages reçus par le professeur.
  Future<Map<String, dynamic>> teacherMessages() =>
      get('/rest/v1/mobile/professeur/messages');

  /// Récupérer le détail d'un message.
  Future<Map<String, dynamic>> teacherMessage(int id) =>
      get('/rest/v1/mobile/professeur/messages/$id');

  /// Marquer un message comme lu.
  Future<Map<String, dynamic>> markTeacherMessageAsRead(
    int id,
  ) =>
      post('/rest/v1/mobile/professeur/messages/$id/lu');

  // ESPACE ADMINISTRATEUR
  Future<Map<String, dynamic>> adminDashboard() =>
      get('/rest/v1/admin/dashboard');

  Future<Map<String, dynamic>> adminEcoles() => get('/rest/v1/admin/ecoles');

  Future<Map<String, dynamic>> adminClasses(int schoolId) =>
      get('/rest/v1/admin/ecoles/$schoolId/classes');

  Future<Map<String, dynamic>> adminClasseEleves(int schoolId, int classId) =>
      get('/rest/v1/admin/ecoles/$schoolId/classes/$classId/eleves');

  Future<Map<String, dynamic>> adminOptions(int schoolId) =>
      get('/rest/v1/admin/ecoles/$schoolId/options');

  Future<Map<String, dynamic>> adminFinanceMouvements({
    int? schoolId,
    String? devise,
    String? sens,
    String? du,
    String? au,
    int page = 1,
    int limite = 30,
  }) =>
      get(
        '/rest/v1/admin/finance/mouvements',
        queryParameters: {
          if (schoolId != null) 'ecole': '$schoolId',
          if (devise != null) 'devise': devise,
          if (sens != null) 'sens': sens,
          if (du != null) 'du': du,
          if (au != null) 'au': au,
          'page': '$page',
          'limite': '$limite',
        },
      );

  Future<Map<String, dynamic>> adminPersonnel({
    int? schoolId,
    int? fonction,
    String? statut,
    String? search,
  }) =>
      get(
        '/rest/v1/admin/personnel',
        queryParameters: {
          if (schoolId != null) 'ecole': '$schoolId',
          if (fonction != null) 'fonction': '$fonction',
          if (statut != null) 'statut': statut,
          if (search != null) 'q': search,
        },
      );

  Future<Map<String, dynamic>> adminAutorisations({
    int? schoolId,
    String? statut,
    String? type,
  }) =>
      get(
        '/rest/v1/admin/autorisations',
        queryParameters: {
          if (schoolId != null) 'ecole': '$schoolId',
          if (statut != null) 'statut': statut,
          if (type != null) 'type': type,
        },
      );

  Future<Map<String, dynamic>> createAdminAutorisation({
    required int schoolId,
    required String type,
    String? mois,
    Map<String, dynamic>? data,
  }) =>
      post(
        '/rest/v1/admin/autorisations',
        body: {
          'ecole': schoolId,
          'type': type,
          if (mois != null) 'mois': mois,
          ...?data,
        },
      );

  Future<Map<String, dynamic>> decideAdminAutorisation({
    required int autorisationId,
    required String decision,
    String? motif,
  }) =>
      post(
        '/rest/v1/admin/autorisations/$autorisationId/decision',
        body: {
          'decision': decision,
          if (motif != null) 'motif': motif,
        },
      );

  Future<Map<String, dynamic>> adminSubmittedNotes({
    int limit = 100,
  }) =>
      get(
        '/rest/v1/mobile/admin/notes',
        queryParameters: {
          'limit': '$limit',
        },
      );

  Future<Map<String, dynamic>> reviewAdminNotes({
    required int evaluationId,
    required String action,
  }) =>
      post(
        '/rest/v1/mobile/admin/evaluations/$evaluationId/notes/$action',
      );

  Future<Map<String, dynamic>> adminPreparations() =>
      get('/rest/v1/mobile/admin/preparations');

  Future<Map<String, dynamic>> reviewAdminPreparation({
    required int preparationId,
    required String decision,
    String commentaire = '',
  }) =>
      post(
        '/rest/v1/mobile/admin/preparations/$preparationId/$decision',
        body: {
          'commentaire': commentaire,
        },
      );

  Future<Map<String, dynamic>> adminUsers({
    int page = 1,
    int limit = 25,
  }) =>
      get(
        '/rest/v1/mobile/admin/utilisateurs',
        queryParameters: {
          'page': '$page',
          'limit': '$limit',
        },
      );

  // =====================================================
  // BULLETINS ANNUELS
  // =====================================================

  Future<Map<String, dynamic>> calculateAnnualReports({
    required int schoolId,
    required int schoolYearId,
    int? sectionId,
    int? classId,
    int? optionId,
  }) =>
      post(
        '/rest/v1/mobile/admin/bulletins/calculer',
        body: {
          'ecoleId': schoolId,
          'anneeScolaireId': schoolYearId,
          if (sectionId != null) 'sectionId': sectionId,
          if (classId != null) 'classeId': classId,
          if (optionId != null) 'optionId': optionId,
        },
      );

  Future<Map<String, dynamic>> adminAnnualReports({
    required int schoolId,
    required int schoolYearId,
    int? sectionId,
    int? classId,
    int? optionId,
  }) =>
      get(
        '/rest/v1/mobile/admin/bulletins',
        queryParameters: {
          'ecole': '$schoolId',
          'anneeScolaire': '$schoolYearId',
          if (sectionId != null) 'section': '$sectionId',
          if (classId != null) 'classe': '$classId',
          if (optionId != null) 'option': '$optionId',
        },
      );
}
