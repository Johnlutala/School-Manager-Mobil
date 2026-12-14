import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:to_do_app/api/authentification.dart';
import 'package:to_do_app/main.dart';
import 'package:to_do_app/models/user.dart';
import 'package:to_do_app/pages/dashboard_shell.dart';
import 'package:to_do_app/routes/app_routes.dart';

void main() {
  testWidgets('shared dashboard shell displays role and account name',
      (tester) async {
    const user = AppUser(
      id: '10',
      username: 'parent10',
      firstname: 'Amina',
      lastname: 'Diallo',
      roles: ['ROLE_PARENT'],
      espace: 'parent',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: DashboardShell(
          title: 'Espace parent',
          color: Color(0xff7B4DD8),
          child: DashboardHeader(
            user: user,
            title: 'Suivi de mes enfants',
            subtitle: 'Présences et informations scolaires',
            color: Color(0xff7B4DD8),
            icon: Icons.family_restroom_rounded,
          ),
        ),
      ),
    );

    expect(find.text('Espace parent'), findsOneWidget);
    expect(find.text('Bonjour, Amina Diallo'), findsOneWidget);
    expect(find.text('Suivi de mes enfants'), findsOneWidget);
  });

  testWidgets('keeps the session after timeout and retries server logout',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'TOKEN': 'access',
      'REFRESH_TOKEN': 'refresh',
      'USER': 'saved-user',
    });
    final response = Completer<http.Response>();
    var requests = 0;
    final client = MockClient((_) {
      requests++;
      return requests <= 2
          ? response.future
          : Future.value(http.Response('', 204));
    });
    addTearDown(client.close);

    await tester.pumpWidget(
      GetMaterialApp(
        home: DashboardShell(
          title: 'Espace parent',
          color: Colors.blue,
          authenticationApi: AuthenticationApi(client: client),
          child: const SizedBox(),
        ),
        getPages: [
          GetPage(
            name: AppRoutes.login,
            page: () => const Scaffold(body: Text('Connexion')),
          ),
        ],
      ),
    );

    Future<void> startLogout() async {
      await tester.tap(find.byTooltip('Déconnexion'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Se déconnecter'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<IconButton>(find.byWidgetPredicate(
              (widget) =>
                  widget is IconButton && widget.tooltip == 'Déconnexion',
            ))
            .onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 6));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Déconnexion du serveur impossible'), findsOneWidget);
      expect(find.textContaining('La session reste ouverte'), findsOneWidget);
    }

    await startLogout();
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('REFRESH_TOKEN'), 'refresh');
    expect(find.text('Espace parent'), findsOneWidget);

    await startLogout();
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(prefs.getString('TOKEN'), isNull);
    expect(prefs.getString('REFRESH_TOKEN'), isNull);
    expect(find.text('Connexion'), findsOneWidget);
  });

  testWidgets('debug startup keeps the session and retries a failed logout',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'TOKEN': 'access',
      'REFRESH_TOKEN': 'refresh',
      'USER': 'saved-user',
    });
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return http.Response('', requests == 1 ? 503 : 204);
    });
    addTearDown(client.close);

    await tester.pumpWidget(SessionStartup(
      resetDebugSession: true,
      authenticationApi: AuthenticationApi(client: client),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Impossible de déconnecter la session précédente.'),
        findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('REFRESH_TOKEN'), 'refresh');
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    expect(find.byType(MyApp), findsOneWidget);
    expect(
        tester.widget<MyApp>(find.byType(MyApp)).initialRoute, AppRoutes.login);
    expect(prefs.getString('REFRESH_TOKEN'), isNull);
    expect(requests, 2);
  });
}
