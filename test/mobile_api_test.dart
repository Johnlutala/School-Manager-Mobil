import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/mobile_api.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'TOKEN': 'test-jwt-token'});
  });

  test('sends authenticated requests to all mobile workflow routes', () async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response(
        jsonEncode({
          'code': '0',
          'message': 'Succès',
          'data': {'ok': true},
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = MobileApi(client: client);

    await api.parentProfile();
    await api.parentChild(12);
    await api.studentProfile();
    await api.teacherGrades();
    await api.saveTeacherGrades(
      courseId: 5,
      grades: {
        '8': {'12': '14'},
      },
    );
    await api.teacherPreparations();
    await api.createTeacherPreparation({'coursId': 5});
    await api.updateTeacherPreparation(9, {'sujet': 'Leçon'});
    await api.submitTeacherPreparation(9);
    await api.adminDashboard();
    await api.adminSubmittedNotes();
    await api.reviewAdminNotes(evaluationId: 8, action: 'valider');
    await api.adminPreparations();
    await api.reviewAdminPreparation(
      preparationId: 9,
      decision: 'corriger',
      commentaire: 'À compléter',
    );
    await api.adminUsers();
    await api.calculateAnnualReports(schoolId: 2, schoolYearId: 3);
    await api.adminAnnualReports(schoolId: 2, schoolYearId: 3);

    expect(requests, hasLength(17));
    for (final request in requests) {
      expect(request.headers['authorization'], 'Bearer test-jwt-token');
      expect(request.headers['accept'], 'application/json');
    }

    final endpoints = requests
        .map((request) => '${request.method} ${request.url.path}')
        .toList();
    expect(
      endpoints,
      [
        'GET /api/rest/v1/mobile/parent/profil',
        'GET /api/rest/v1/mobile/parent/enfants/12',
        'GET /api/rest/v1/mobile/eleve/profil',
        'GET /api/rest/v1/mobile/professeur/cotations',
        'POST /api/rest/v1/mobile/professeur/cotations',
        'GET /api/rest/v1/mobile/professeur/preparations',
        'POST /api/rest/v1/mobile/professeur/preparations',
        'PATCH /api/rest/v1/mobile/professeur/preparations/9',
        'POST /api/rest/v1/mobile/professeur/preparations/9/soumettre',
        'GET /api/rest/v1/mobile/admin/tableau-de-bord',
        'GET /api/rest/v1/mobile/admin/notes',
        'POST /api/rest/v1/mobile/admin/evaluations/8/notes/valider',
        'GET /api/rest/v1/mobile/admin/preparations',
        'POST /api/rest/v1/mobile/admin/preparations/9/corriger',
        'GET /api/rest/v1/mobile/admin/utilisateurs',
        'POST /api/rest/v1/mobile/admin/bulletins/calculer',
        'GET /api/rest/v1/mobile/admin/bulletins',
      ],
    );

    expect(requests[4].headers['content-type'], 'application/json');
    expect(
      jsonDecode(requests[4].body),
      {
        'coursId': 5,
        'action': 'enregistrer',
        'mode': 'noter',
        'notes': {
          '8': {'12': '14'},
        },
      },
    );
    expect(requests[7].body, '{"sujet":"Leçon"}');
    expect(
      jsonDecode(requests[13].body),
      {'commentaire': 'À compléter'},
    );
    expect(requests[15].url.queryParameters, isEmpty);
    expect(requests[16].url.queryParameters, {
      'ecole': '2',
      'anneeScolaire': '3',
    });

    client.close();
  });

  test('reports API errors instead of treating them as successful data', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'code': '1',
          'message': 'Accès refusé.',
          'errors': [],
        }),
        403,
        headers: {'content-type': 'application/json'},
      );
    });
    final api = MobileApi(client: client);

    await expectLater(
      api.parentProfile(),
      throwsA(
        isA<MobileApiException>().having(
          (error) => error.message,
          'message',
          'Accès refusé.',
        ),
      ),
    );
    client.close();
  });

  test('requests the parent presence report for the selected dates', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/rest/v1/parent/presences');
      expect(request.url.queryParameters, {
        'from': '2024-02-01',
        'to': '2024-02-29',
      });
      return http.Response(
        jsonEncode({'code': '0', 'data': {'enfants': []}}),
        200,
      );
    });
    await MobileApi(client: client).parentPresenceReport(
      from: DateTime(2024, 2, 1),
      to: DateTime(2024, 2, 29),
    );
    client.close();
  });

  test('refuses protected requests when no token is stored', () async {
    SharedPreferences.setMockInitialValues({});
    var requestSent = false;
    final client = MockClient((_) async {
      requestSent = true;
      return http.Response('{}', 200);
    });

    await expectLater(
      MobileApi(client: client).studentProfile(),
      throwsA(isA<MobileApiException>()),
    );
    expect(requestSent, isFalse);
    client.close();
  });
}
