import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_app/models/user.dart';
import 'package:to_do_app/pages/dashboard_shell.dart';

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
}
