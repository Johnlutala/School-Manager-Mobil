import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/pages/Parent/message_parent.dart';
import 'package:to_do_app/pages/messaging_inbox.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('personnel envoie à la direction de son école', (tester) async {
    SharedPreferences.setMockInitialValues({'TOKEN': 'test-token'});
    final requests = <http.Request>[];
    final messages = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/ecoles')) {
        return http.Response(
            jsonEncode({
              'data': {
                'ecoles': [
                  {'id': 8, 'nom': 'École A'}
                ]
              }
            }),
            200);
      }
      if (request.method == 'POST') {
        messages.add({
          'id': 1,
          'contenu': jsonDecode(request.body)['contenu'],
          'deParent': true,
        });
      }
      return http.Response(
          jsonEncode({
            'data': {'messages': messages}
          }),
          200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body:
            MessagesParentPage(api: MobileApi(client: client), isParent: false),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('École A'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Bonjour direction');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    final sent = requests.singleWhere((request) => request.method == 'POST');
    expect(sent.url.path, '/api/rest/v1/mobile/messagerie/ecoles/8');
    expect(jsonDecode(sent.body), {'contenu': 'Bonjour direction'});
    expect(find.text('Bonjour direction'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('la direction répond à une conversation parent', (tester) async {
    SharedPreferences.setMockInitialValues({'TOKEN': 'test-token'});
    final requests = <http.Request>[];
    final messages = <Map<String, dynamic>>[
      {'id': 1, 'contenu': 'Message parent', 'deMoi': false}
    ];
    final client = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/conversations')) {
        return http.Response(
            jsonEncode({
              'data': {
                'conversations': [
                  {
                    'type': 'parent',
                    'personneId': 4,
                    'ecoleId': 8,
                    'nom': 'Parent',
                    'ecole': 'École A',
                    'dernierMessage': 'Message parent',
                    'nonLus': 1
                  }
                ],
                'anciensMessagesNonLus': 0,
                'nonLus': 1
              }
            }),
            200);
      }
      if (request.method == 'POST') {
        messages.add({
          'id': 2,
          'contenu': jsonDecode(request.body)['contenu'],
          'deMoi': true
        });
      }
      return http.Response(
          jsonEncode({
            'data': {'messages': messages}
          }),
          200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(
        MaterialApp(home: MessagingInboxPage(api: MobileApi(client: client))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parent · École A'));
    await tester.pumpAndSettle();
    expect(find.text('Message parent'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Réponse direction');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    final sent = requests.singleWhere((request) => request.method == 'POST');
    expect(sent.url.path,
        '/api/rest/v1/mobile/messagerie/conversations/parent/4/8');
    expect(jsonDecode(sent.body), {'contenu': 'Réponse direction'});
    expect(find.text('Réponse direction'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'la messagerie signale une erreur et conserve le texte non envoyé',
      (tester) async {
    SharedPreferences.setMockInitialValues({'TOKEN': 'test-token'});
    var listRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/conversations')) {
        listRequests++;
        if (listRequests == 1) {
          return http.Response('{"message":"Indisponible"}', 503);
        }
        return http.Response(
            jsonEncode({
              'data': {
                'conversations': [
                  {
                    'type': 'parent',
                    'personneId': 4,
                    'ecoleId': 8,
                    'nom': 'Parent',
                    'ecole': 'École A',
                    'dernierMessage': 'Bonjour',
                    'nonLus': 0
                  }
                ],
                'anciensMessagesNonLus': 0
              }
            }),
            200);
      }
      if (request.method == 'POST') {
        return http.Response('{"message":"Envoi refusé"}', 403);
      }
      return http.Response('{"data":{"messages":[]}}', 200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(MaterialApp(
        home:
            MessagingInboxPage(api: MobileApi(client: client), isAdmin: true)));
    await tester.pumpAndSettle();
    expect(find.textContaining('Impossible de charger la messagerie'),
        findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parent · École A'));
    await tester.pumpAndSettle();
    expect(find.text('Aucun message dans cette conversation.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'À conserver');
    await tester.tap(find.byTooltip('Envoyer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Envoi impossible'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'À conserver');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('affiche les coches selon la présence et la lecture',
      (tester) async {
    SharedPreferences.setMockInitialValues({'TOKEN': 'test-token'});
    var online = false;
    var read = false;
    final client = MockClient((request) async {
      if (request.url.path.endsWith('/conversations')) {
        return http.Response(
            jsonEncode({
              'data': {
                'conversations': [
                  {
                    'type': 'parent',
                    'personneId': 4,
                    'ecoleId': 8,
                    'nom': 'Parent',
                    'ecole': 'École A',
                    'dernierMessage': 'Bonjour',
                    'nonLus': 0
                  }
                ],
                'anciensMessagesNonLus': 0
              }
            }),
            200);
      }
      return http.Response(
          jsonEncode({
            'data': {
              'destinataireEnLigne': online,
              'messages': [
                {'contenu': 'Reçu', 'deMoi': false},
                {
                  'contenu': 'Envoyé',
                  'deMoi': true,
                  'luParDestinataire': read,
                }
              ]
            }
          }),
          200);
    });
    addTearDown(client.close);
    await tester.pumpWidget(MaterialApp(
        home:
            MessagingInboxPage(api: MobileApi(client: client), isAdmin: true)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parent · École A'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.done_rounded), findsOneWidget);
    expect(find.byIcon(Icons.done_all_rounded), findsNothing);
    expect(
      tester
          .widget<Align>(find
              .ancestor(
                of: find.text('Reçu'),
                matching: find.byWidgetPredicate((widget) =>
                    widget is Align &&
                    widget.alignment == Alignment.centerLeft),
              )
              .first)
          .alignment,
      Alignment.centerLeft,
    );
    expect(
      tester
          .widget<Align>(find
              .ancestor(
                of: find.text('Envoyé'),
                matching: find.byWidgetPredicate((widget) =>
                    widget is Align &&
                    widget.alignment == Alignment.centerRight),
              )
              .first)
          .alignment,
      Alignment.centerRight,
    );

    online = true;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    var icon = tester.widget<Icon>(find.byIcon(Icons.done_all_rounded));
    expect(icon.color, const Color(0xff667085));

    read = true;
    online = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    icon = tester.widget<Icon>(find.byIcon(Icons.done_all_rounded));
    expect(icon.color, const Color(0xff34B7F1));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
