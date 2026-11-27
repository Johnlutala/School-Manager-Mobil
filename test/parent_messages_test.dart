import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/pages/Parent/message_parent.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({'TOKEN': 'test-token'}));

  testWidgets('choisit une école et envoie un message à sa direction',
      (tester) async {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      final data = request.url.path.endsWith('/messages')
          ? {
              'ecoles': [
                {'id': 1, 'nom': 'École A'},
                {'id': 2, 'nom': 'École B'},
              ]
            }
          : {
              'messages': request.method == 'POST'
                  ? [
                      {'id': 1, 'contenu': 'Bonjour', 'deParent': true}
                    ]
                  : []
            };
      return http.Response(jsonEncode({'code': '0', 'data': data}), 200);
    });

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: MessagesParentPage(api: MobileApi(client: client))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('École A'), findsOneWidget);
    expect(find.text('École B'), findsOneWidget);
    await tester.tap(find.text('École B'));
    await tester.pumpAndSettle();
    expect(requests.last.url.path, '/api/rest/v1/mobile/parent/messages/2');
    expect(find.text('Commencez votre conversation avec la direction.'),
        findsOneWidget);

    await tester.enterText(find.byType(TextField), ' Bonjour ');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(requests.last.method, 'POST');
    expect(jsonDecode(requests.last.body), {'contenu': 'Bonjour'});
    expect(find.text('Bonjour'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty);
    client.close();
  });

  testWidgets('conserve le texte lorsque l’envoi échoue', (tester) async {
    final client = MockClient((request) async {
      if (request.method == 'POST') {
        return http.Response(
            jsonEncode({'code': '1', 'message': 'Envoi refusé'}), 403);
      }
      final data = request.url.path.endsWith('/messages')
          ? {
              'ecoles': [
                {'id': 1, 'nom': 'École'}
              ]
            }
          : {'messages': []};
      return http.Response(jsonEncode({'code': '0', 'data': data}), 200);
    });
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: MessagesParentPage(api: MobileApi(client: client))),
    ));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'À conserver');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Envoi impossible'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'À conserver');
    client.close();
  });
}
