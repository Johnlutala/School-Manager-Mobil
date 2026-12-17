import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_app/pages/Professeur/horaire_prof.dart';

void main() {
  testWidgets('renders teacher schedule using the dashboard API fields', (
    tester,
  ) async {
    final schedule = [
      {
        'id': 31,
        'jour': 'Lundi',
        'ordreJour': 1,
        'heureDebut': '08:00',
        'heureFin': '08:50',
        'cours': 'Physique',
        'classe': '4e Humanité',
        'statut': 'PREVU',
      },
      {
        'id': 32,
        'jour': 'Mardi',
        'ordreJour': 2,
        'heureDebut': '08:00',
        'heureFin': '08:50',
        'cours': 'Français',
        'classe': '4e Humanité',
        'statut': 'PREVU',
      },
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: EmploiDuTempsPage(schedule: schedule),
      ),
    );

    expect(find.text('Physique'), findsOneWidget);
    expect(find.text('Français'), findsOneWidget);
    expect(find.text('4e Humanité'), findsNWidgets(2));
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('shows the empty state when no teacher schedule is returned', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: EmploiDuTempsPage(schedule: []),
      ),
    );

    expect(
      find.text('Aucun créneau horaire disponible'),
      findsOneWidget,
    );
  });
}
