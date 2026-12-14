import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/pages/Parent/enfant.dart';
import 'package:to_do_app/pages/Parent/message_parent.dart';
import 'package:to_do_app/pages/Parent/profil_parent.dart';
import 'package:to_do_app/pages/dashboard_parent.dart';

class _ParentApi extends MobileApi {
  _ParentApi({this.hasSchool = false});

  final bool hasSchool;
  final messages = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> parentProfile() async => {
        'parent': {'nom': 'Diallo', 'prenom': 'Amina'},
        'enfants': [
          {'id': 12, 'nom': 'Nadia'},
        ],
      };

  @override
  Future<Map<String, dynamic>> parentUnreadMessages() async => {'nonLus': 2};

  @override
  Future<Map<String, dynamic>> parentPresenceReport({
    required DateTime from,
    required DateTime to,
  }) async =>
      {
        'enfants': [
          {
            'nom': 'Nadia',
            'presences': [
              {
                'date': from.toIso8601String().substring(0, 10),
                'statut': 'present',
                'heureArrivee': '09:00',
              }
            ],
          }
        ]
      };

  @override
  Future<Map<String, dynamic>> parentMessageSchools() async => {
        'ecoles': hasSchool
            ? [
                {'id': 8, 'nom': 'École A'}
              ]
            : [],
      };

  @override
  Future<Map<String, dynamic>> parentMessages(int schoolId) async =>
      {'messages': messages};

  @override
  Future<Map<String, dynamic>> sendParentMessage(
      int schoolId, String content) async {
    messages.add({'contenu': content, 'deParent': true});
    return {};
  }
}

class _RetryPresenceApi extends _ParentApi {
  int attempts = 0;

  @override
  Future<Map<String, dynamic>> parentPresenceReport({
    required DateTime from,
    required DateTime to,
  }) async {
    attempts++;
    if (attempts == 1) throw Exception('Erreur de chargement');
    return super.parentPresenceReport(from: from, to: to);
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('les raccourcis et le menu ouvrent les rubriques parent',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardParent(api: _ParentApi())),
    );
    await tester.pumpAndSettle();
    expect(find.text('MANAGER SCHOOL'), findsOneWidget);
    expect(find.text('Bienvenue dans votre espace, Diallo Amina.'),
        findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Mes enfants'));
    await tester.pumpAndSettle();
    expect(find.byType(EnfantsPage), findsOneWidget);
    expect(find.text('Nadia'), findsOneWidget);
    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mon profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilParentPage), findsOneWidget);
    await tester.tap(find.text('Accueil'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Messages').last);
    await tester.pumpAndSettle();
    expect(find.byType(MessagesParentPage), findsOneWidget);
    expect(find.text('Accueil'), findsOneWidget);
  });

  testWidgets('le tableau de bord reste lisible sur un petit écran',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.3)),
        child: child!,
      ),
      home: DashboardParent(api: _ParentApi()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Suivi scolaire'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Menu parent'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Accueil').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suivi scolaire'));
    await tester.pumpAndSettle();
    expect(find.byType(EnfantsPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la messagerie parent conserve l’envoi après harmonisation',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardParent(api: _ParentApi(hasSchool: true))),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Messagerie'));
    await tester.pumpAndSettle();
    expect(find.text('École A'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Bonjour');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Bonjour'), findsOneWidget);
    expect(find.text('Accueil'), findsOneWidget);
  });

  testWidgets('le tableau de bord présente le résumé de chaque enfant',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardParent(api: _ParentApi())),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Présences de vos enfants'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Nadia'), findsOneWidget);
    expect(find.text('Présences'), findsOneWidget);
    expect(find.text('Absences'), findsOneWidget);
    expect(find.text('Retards'), findsOneWidget);
  });

  testWidgets('le résumé signale une erreur et permet de réessayer',
      (tester) async {
    final api = _RetryPresenceApi();
    await tester.pumpWidget(MaterialApp(home: DashboardParent(api: api)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Réessayer'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Impossible de charger les présences'),
        findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(api.attempts, 2);
    expect(find.text('Présences'), findsOneWidget);
  });
}
