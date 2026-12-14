import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/models/admin_models.dart';
import 'package:to_do_app/pages/Admin/admin_ecoles.dart';
import 'package:to_do_app/pages/Admin/admin_classe_eleves.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({'TOKEN': 'test-token'});
  });

  testWidgets('affiche les classes et options de la réponse API',
      (tester) async {
    final client = MockClient((request) async {
      final path = request.url.path;
      final Object data;
      if (path.endsWith('/ecoles')) {
        data = [
          {'id': 1, 'nom': 'École test', 'eleves': 3},
        ];
      } else if (path.endsWith('/classes')) {
        data = {
          'ecole': {'id': 1, 'nom': 'École test'},
          'items': [
            {
              'id': 1,
              'nom': 'Classe test',
              'eleves': 3,
              'elevesPayes': 1,
              'tauxPaiement': 33,
              'encaisse': [],
            },
          ],
        };
      } else if (path.endsWith('/options')) {
        data = {
          'ecole': {'id': 1, 'nom': 'École test'},
          'items': [
            {
              'id': 4,
              'nom': 'Pédagogique',
              'eleves': 0,
              'elevesPayes': 0,
              'tauxPaiement': 0,
              'encaisse': [],
            },
            {
              'id': 6,
              'nom': 'Scientifique',
              'eleves': 3,
              'elevesPayes': 6,
              'tauxPaiement': 100,
              'encaisse': {'USD': 355, 'CDF': 400000},
            },
          ],
        };
      } else {
        throw StateError('Requête inattendue : $path');
      }
      return http.Response(
        jsonEncode({'code': '0', 'message': 'Succès', 'data': data}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(home: AdminEcolesPage(api: MobileApi(client: client))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('École test'));
    await tester.pumpAndSettle();

    expect(find.text('Classe test'), findsOneWidget);
    expect(find.text('1/3 élèves payés'), findsOneWidget);

    await tester.tap(find.text('Options'));
    await tester.pumpAndSettle();
    expect(find.text('Pédagogique'), findsOneWidget);
    expect(find.text('Scientifique'), findsOneWidget);
    expect(find.text('6/3 élèves payés'), findsOneWidget);
    expect(find.text('355 USD'), findsOneWidget);
    expect(find.text('400000 CDF'), findsOneWidget);
  });

  testWidgets('signale une réponse de classes invalide', (tester) async {
    final client = MockClient((request) async {
      final data = request.url.path.endsWith('/ecoles')
          ? [
              {'id': 1, 'nom': 'École test'},
            ]
          : <String, dynamic>{};
      return http.Response(
        jsonEncode({'code': '0', 'data': data}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      MaterialApp(home: AdminEcolesPage(api: MobileApi(client: client))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('École test'));
    await tester.pumpAndSettle();

    expect(find.textContaining('La réponse API des classes est invalide'),
        findsOneWidget);
    expect(find.text('Aucune classe'), findsNothing);
  });

  test('rejette une liste de montants non vide', () {
    expect(
      () => AdminClassRepartition.fromJson({
        'encaisse': [355],
      }),
      throwsFormatException,
    );
  });

  testWidgets('affiche l’erreur de session lors de la nouvelle tentative',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient((request) async {
      throw StateError('Aucune requête ne doit être envoyée sans session.');
    });
    addTearDown(client.close);
    await tester.pumpWidget(MaterialApp(
      home: AdminClasseElevesPage(
        api: MobileApi(client: client),
        ecole: AdminSchool(
          id: 1,
          nom: 'École',
          eleves: 0,
          enseignants: 0,
          personnel: 0,
          finance: {},
        ),
        classe: AdminClassRepartition(
          id: 1,
          nom: '7e A',
          eleves: 0,
          elevesPayes: 0,
          tauxPaiement: 0,
          encaisse: {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('Veuillez vous reconnecter'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Veuillez vous reconnecter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
