import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/pages/Admin/admin_ecoles.dart';
import 'package:to_do_app/pages/Admin/admin_autorisations.dart';
import 'package:to_do_app/pages/Admin/admin_classe_eleves.dart';
import 'package:to_do_app/pages/Admin/admin_finances.dart';
import 'package:to_do_app/pages/Admin/admin_personnel.dart';
import 'package:to_do_app/pages/Admin/profil_admin.dart';
import 'package:to_do_app/pages/dashboard_admin.dart';
import 'package:to_do_app/pages/messaging_inbox.dart';

class _DashboardApi extends MobileApi {
  _DashboardApi({this.fail = false});

  final bool fail;

  @override
  Future<Map<String, dynamic>> adminDashboard() async {
    if (fail) throw const MobileApiException('Erreur de chargement');
    return {'eleves': 12, 'enseignants': 3, 'ecoles': 2, 'personnel': 4};
  }

  @override
  Future<Map<String, dynamic>> adminEcoles() async => {
        'data': [
          {'id': 1, 'nom': 'École test', 'eleves': 1},
        ],
      };

  @override
  Future<Map<String, dynamic>> adminClasses(int schoolId) async => {
        'items': [
          {'id': 1, 'nom': 'Classe test', 'eleves': 1, 'encaisse': []},
        ],
      };

  @override
  Future<Map<String, dynamic>> adminOptions(int schoolId) async =>
      {'items': []};

  @override
  Future<Map<String, dynamic>> adminClasseEleves(
          int schoolId, int classId) async =>
      {'items': []};

  @override
  Future<Map<String, dynamic>> messageConversations() async => {
        'conversations': [
          {
            'type': 'parent',
            'personneId': 4,
            'ecoleId': 8,
            'nom': 'Parent test',
            'ecole': 'École A',
            'dernierMessage': 'Bonjour',
            'nonLus': 1,
          }
        ],
        'anciensMessagesNonLus': 0,
      };

  @override
  Future<Map<String, dynamic>> messageConversation(
          String type, int personId, int schoolId) async =>
      {
        'messages': [
          {'contenu': 'Bonjour', 'deMoi': false},
        ],
      };
}

class _RetryDashboardApi extends _DashboardApi {
  int attempts = 0;

  @override
  Future<Map<String, dynamic>> adminDashboard() async {
    if (attempts++ == 0) {
      throw const MobileApiException('Erreur de chargement');
    }
    return {};
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('la navigation reste visible sur chaque onglet', (tester) async {
    SharedPreferences.setMockInitialValues({
      'USER': jsonEncode({
        'id': '1',
        'firstname': 'Marie',
        'lastname': 'Mbuyi',
        'username': 'marie',
        'roles': ['admin'],
        'espace': 'admin',
      }),
    });
    await tester.pumpWidget(
      MaterialApp(home: DashboardAdmin(api: _DashboardApi())),
    );
    await tester.pumpAndSettle();

    void expectNavigation() {
      for (final label in ['Accueil', 'Finances', 'Profil']) {
        expect(find.byTooltip(label), findsOneWidget);
      }
      for (final label in ['Écoles', 'Autorisations', 'Personnel']) {
        expect(find.byTooltip(label), findsNothing);
      }
    }

    expectNavigation();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expectNavigation();
    expect(find.byType(ProfilAdminPage), findsOneWidget);
    expect(find.text('Marie Mbuyi'), findsOneWidget);
    expect(find.text('marie'), findsOneWidget);

    await tester.tap(find.byTooltip('Finances'));
    await tester.pumpAndSettle();
    expectNavigation();
    expect(find.byType(AdminFinancesPage), findsOneWidget);
    expect(find.text('Mouvements financiers'), findsOneWidget);

    await tester.tap(find.byTooltip('Accueil'));
    await tester.pumpAndSettle();
    expectNavigation();
    expect(find.text('MANAGER SCHOOL'), findsOneWidget);
  });

  testWidgets('le profil reste accessible si le tableau de bord échoue',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardAdmin(api: _DashboardApi(fail: true))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Erreur de chargement'), findsOneWidget);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Informations du profil indisponibles.'), findsOneWidget);
    expect(find.byTooltip('Accueil'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('Erreur de chargement'), findsOneWidget);
  });

  testWidgets('la nouvelle tentative recharge le tableau de bord',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardAdmin(api: _RetryDashboardApi())),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Erreur de chargement'), findsOneWidget);
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.text('MANAGER SCHOOL'), findsOneWidget);
  });

  testWidgets(
      'les raccourcis et la navigation restent utilisables sur petit écran',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: DashboardAdmin(api: _DashboardApi()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Accueil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Écoles'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminEcolesPage), findsOneWidget);
  });

  testWidgets('la barre reste accessible dans les rubriques et leurs détails',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardAdmin(api: _DashboardApi())),
    );
    await tester.pumpAndSettle();

    void expectNavigation() {
      for (final label in ['Accueil', 'Finances', 'Profil']) {
        expect(find.byTooltip(label), findsOneWidget);
      }
    }

    await tester.tap(find.text('Écoles'));
    await tester.pumpAndSettle();
    expectNavigation();
    await tester.tap(find.text('École test'));
    await tester.pumpAndSettle();
    expectNavigation();
    await tester.tap(find.text('Classe test'));
    await tester.pumpAndSettle();
    expect(find.byType(AdminClasseElevesPage), findsOneWidget);
    expectNavigation();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Classe test'), findsOneWidget);
    expectNavigation();
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilAdminPage), findsOneWidget);
    expectNavigation();

    await tester.tap(find.byTooltip('Accueil'));
    await tester.pumpAndSettle();
    for (final entry in {
      'Personnel': AdminPersonnelPage,
      'Autorisations': AdminAutorisationsPage,
    }.entries) {
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(find.byType(entry.value), findsOneWidget);
      expectNavigation();
      await tester.tap(find.byTooltip('Accueil'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('le menu ouvre la messagerie avec navigation persistante',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: DashboardAdmin(api: _DashboardApi())),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.byType(MessagingInboxPage), findsOneWidget);
    expect(find.text('Parent test · École A'), findsOneWidget);
    expect(find.byTooltip('Contacter la direction'), findsNothing);
    expect(find.byTooltip('Profil'), findsOneWidget);
    await tester.tap(find.text('Parent test · École A'));
    await tester.pumpAndSettle();
    expect(find.text('Bonjour'), findsOneWidget);
    expect(find.byTooltip('Accueil'), findsOneWidget);
    await tester.tap(find.byTooltip('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilAdminPage), findsOneWidget);
  });
}
