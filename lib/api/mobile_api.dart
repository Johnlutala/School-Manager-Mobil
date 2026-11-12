import 'dart:async';
import 'dart:convert';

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

  final SessionService _sessionService;
  final http.Client _client;

  Future<Map<String, dynamic>> get(
    String endpoint, {
    Map<String, String?> queryParameters = const {},
  }) {
    return _send('GET', endpoint, queryParameters: queryParameters);
  }

  Future<Map<String, dynamic>> post(
    String endpoint, {
    Map<String, dynamic> body = const {},
  }) {
    return _send('POST', endpoint, body: body);
  }

  Future<Map<String, dynamic>> patch(
    String endpoint, {
    required Map<String, dynamic> body,
  }) {
    return _send('PATCH', endpoint, body: body);
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String endpoint, {
    Map<String, String?> queryParameters = const {},
    Map<String, dynamic>? body,
  }) async {
    final token = await _sessionService.token();
    if (token == null || token.isEmpty) {
      throw const MobileApiException('Votre session a expiré.');
    }

    final request = http.Request(method, _uri(endpoint, queryParameters))
      ..headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      });
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    final http.Response response;
    try {
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));
      response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 20));
    } on TimeoutException {
      throw const MobileApiException(
        'Le serveur met trop de temps à répondre. Réessayez.',
      );
    } on http.ClientException {
      throw const MobileApiException(
        'Impossible de joindre le serveur. Vérifiez votre connexion.',
      );
    }

    final dynamic decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      throw const MobileApiException('La réponse du serveur est invalide.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw MobileApiException(
        'La réponse du serveur est invalide (${response.statusCode}).',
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

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const MobileApiException(
        'La réponse du serveur ne contient pas de données valides.',
      );
    }
    return data;
  }

  Uri _uri(String endpoint, Map<String, String?> queryParameters) {
    final baseUrl = ApiConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
    final path = endpoint.replaceFirst(RegExp(r'^/+'), '');
    final uri = Uri.parse('$baseUrl/$path');
    final parameters = Map<String, String>.fromEntries(
      queryParameters.entries
          .where((entry) => entry.value != null && entry.value!.isNotEmpty)
          .map((entry) => MapEntry(entry.key, entry.value!)),
    );
    return parameters.isEmpty ? uri : uri.replace(queryParameters: parameters);
  }

  Future<Map<String, dynamic>> me() => get('/rest/v1/mobile/me');

  Future<Map<String, dynamic>> studentSchedule() =>
      get('/rest/v1/mobile/eleve/emploi-du-temps');

  Future<Map<String, dynamic>> studentProfile() =>
      get('/rest/v1/mobile/eleve/profil');

  Future<Map<String, dynamic>> studentPresences() => studentProfile();

  Future<Map<String, dynamic>> parentChildren() =>
      get('/rest/v1/mobile/parent/enfants');

  Future<Map<String, dynamic>> parentProfile() =>
      get('/rest/v1/mobile/parent/profil');

  Future<Map<String, dynamic>> parentChild(int id) =>
      get('/rest/v1/mobile/parent/enfants/$id');

  Future<Map<String, dynamic>> parentPresences() => parentProfile();

  Future<Map<String, dynamic>> teacherDashboard() =>
      get('/rest/v1/mobile/professeur/tableau-de-bord');

  Future<Map<String, dynamic>> teacherGrades({int limit = 100}) => get(
        '/rest/v1/mobile/professeur/cotations',
        queryParameters: {'limit': '$limit'},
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

  Future<Map<String, dynamic>> submitTeacherPreparation(int id) =>
      post('/rest/v1/mobile/professeur/preparations/$id/soumettre');

  Future<Map<String, dynamic>> adminDashboard() =>
      get('/rest/v1/mobile/admin/tableau-de-bord');

  Future<Map<String, dynamic>> adminSubmittedNotes({int limit = 100}) => get(
        '/rest/v1/mobile/admin/notes',
        queryParameters: {'limit': '$limit'},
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
        body: {'commentaire': commentaire},
      );

  Future<Map<String, dynamic>> adminUsers({
    int page = 1,
    int limit = 25,
  }) =>
      get(
        '/rest/v1/mobile/admin/utilisateurs',
        queryParameters: {'page': '$page', 'limit': '$limit'},
      );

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

  Future<Map<String, dynamic>> teacherGradePeriods(int courseId) => get(
        '/rest/v1/mobile/professeur/cotations/periodes',
        queryParameters: {
          'coursId': '$courseId',
        },
      );
}
