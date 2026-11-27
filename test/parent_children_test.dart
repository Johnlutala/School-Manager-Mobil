import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/pages/Parent/enfant.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ouvre le dossier de l’enfant lié avec ses données validées',
      (tester) async {
    SharedPreferences.setMockInitialValues({'TOKEN': 'test-token'});
    final paths = <String>[];
    final client = MockClient((request) async {
      paths.add(request.url.path);
      final child = {
        'id': 12,
        'nom': 'Nadia',
        'classe': {'nom': 'Sixième'},
        'ecole': {'nom': 'École A'}
      };
      final data = request.url.path.endsWith('/profil')
          ? {
              'parent': {'nom': 'Parent'},
              'enfants': [child]
            }
          : {
              'eleve': child,
              'emploiDuTemps': [
                {'jour': 'Lundi', 'cours': 'Mathématiques'}
              ],
              'presences': [
                {'date': '2026-11-20', 'statut': 'Présent'}
              ],
              'notes': [
                {
                  'evaluation': 'Contrôle',
                  'cours': 'Mathématiques',
                  'cote': 14,
                  'bareme': 20
                }
              ],
            };
      return http.Response(jsonEncode({'code': '0', 'data': data}), 200);
    });

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: EnfantsPage(api: MobileApi(client: client))),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Nadia'), 200);
    await tester.tap(find.text('Nadia'));
    await tester.pumpAndSettle();
    expect(paths.last, '/api/rest/v1/mobile/parent/enfants/12');
    expect(find.text('Dossier scolaire'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Mathématiques'), 200);
    expect(find.text('Mathématiques'), findsAtLeastNWidgets(1));
    await tester.scrollUntilVisible(find.text('Présent'), 200);
    await tester.scrollUntilVisible(find.text('14/20'), 200);
    await tester.scrollUntilVisible(find.text('Bulletin indisponible'), 200);
    client.close();
  });
}
