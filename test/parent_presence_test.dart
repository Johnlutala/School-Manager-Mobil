import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_app/api/mobile_api.dart';
import 'package:to_do_app/pages/Parent/enfant.dart';
import 'package:to_do_app/pages/Parent/presence_parent.dart';

class _ChildApi extends MobileApi {
  _ChildApi(this.year);

  final int year;

  @override
  Future<Map<String, dynamic>> parentProfile() async => {
        'enfants': [
          {'id': 12, 'nom': 'Nadia'}
        ]
      };

  @override
  Future<Map<String, dynamic>> parentChild(int id) async => {
        'eleve': {'id': id, 'nom': 'Nadia'},
        'emploiDuTemps': [],
        'presences': [
          {
            'date': '$year-02-01',
            'statut': 'present',
            'heureArrivee': '06:15',
          },
          {
            'date': '$year-02-02',
            'statut': 'absent',
            'observation': 'Malade',
          },
          {
            'date': '$year-02-03',
            'statut': 'retard',
            'heureArrivee': '09:00',
          },
        ]
      };
}

class _InvalidPresenceApi extends _ChildApi {
  _InvalidPresenceApi() : super(2024);

  @override
  Future<Map<String, dynamic>> parentChild(int id) async {
    final dossier = await super.parentChild(id);
    dossier['presences'] = ['donnée invalide'];
    return dossier;
  }
}

void main() {
  test('résume les jours renseignés jusqu’à la date du jour', () {
    final month = PresenceMonth(
      month: DateTime(2024, 2),
      today: DateTime(2024, 2, 12),
      records: [
        {'date': '2024-02-01', 'statut': 'present'},
        {'date': '2024-02-02', 'statut': 'absent'},
        {'date': '2024-02-03', 'statut': 'absent', 'observation': 'Malade'},
        {'date': '2024-02-04', 'statut': 'retard', 'heureArrivee': '09:00'},
        {'date': '2024-02-20', 'statut': 'present'},
        {'date': '2024-01-03', 'statut': 'present'},
      ],
    );
    expect(month.daysInMonth, 29);
    expect(month.elapsedDays, 12);
    expect(month.elapsedRecords.length, 4);
    expect(month.present, 1);
    expect(month.absent, 2);
    expect(month.withReason, 1);
    expect(month.late, 1);
    expect(month.days[4]!.arrival, '09:00');
    expect(month.days[5], isNull);
  });

  test('gère les mois passés et futurs sans inventer des absences', () {
    final past = PresenceMonth(
        records: [], month: DateTime(2023, 2), today: DateTime(2024, 2, 12));
    final future = PresenceMonth(
        records: [], month: DateTime(2024, 3), today: DateTime(2024, 2, 12));
    expect(past.daysInMonth, 28);
    expect(past.elapsedDays, 28);
    expect(past.absent, 0);
    expect(future.elapsedDays, 0);
    expect(future.present, 0);
    for (final entry in {
      DateTime(2023, 2): 28,
      DateTime(2024, 2): 29,
      DateTime(2024, 4): 30,
      DateTime(2024, 12): 31,
    }.entries) {
      final month = PresenceMonth(
        records: [],
        month: entry.key,
        today: DateTime(2025),
      );
      expect(month.daysInMonth, entry.value);
      expect(month.elapsedDays, entry.value);
    }
  });

  test('signale les dates invalides et les doublons', () {
    expect(
      () => PresenceMonth(
        records: [
          {'date': '2024-02-30', 'statut': 'present'}
        ],
        month: DateTime(2024, 2),
        today: DateTime(2024, 2, 12),
      ),
      throwsFormatException,
    );
    expect(
      () => PresenceMonth(
        records: [
          {'date': '2024-02-01', 'statut': 'present'},
          {'date': '2024-02-01', 'statut': 'absent'}
        ],
        month: DateTime(2024, 2),
        today: DateTime(2024, 2, 12),
      ),
      throwsFormatException,
    );
  });

  testWidgets('filtre le mois et affiche les arrivées et les motifs',
      (tester) async {
    final year = DateTime.now().year - 1;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: EnfantsPage(api: _ChildApi(year))),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nadia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Présence'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Année précédente'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Février $year').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Février $year').last);
    await tester.pumpAndSettle();
    expect(find.text('Lundi'), findsOneWidget);
    expect(find.text('Oui'), findsOneWidget);
    expect(find.text('M'), findsOneWidget);
    expect(find.text('R'), findsOneWidget);
    expect(find.text('Malade'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Heures d’arrivée'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('03 Février : 09:00 · Retard'), findsOneWidget);
    expect(find.text('Motifs : Malade'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('le calendrier reste lisible sur petit écran avec texte agrandi',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final month = PresenceMonth(
      records: [
        {'date': '2024-04-01', 'statut': 'present', 'heureArrivee': '09:00'},
        {'date': '2024-04-02', 'statut': 'absent', 'observation': 'Malade'},
      ],
      month: DateTime(2024, 4),
      today: DateTime(2024, 4, 12),
    );
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(1.3),
        ),
        child: Scaffold(
          body: ListView(children: [
            PresenceCalendar(month: month),
            PresenceSummary(month: month),
            PresenceArrivals(month: month),
          ]),
        ),
      ),
    ));
    expect(find.text('Oui'), findsOneWidget);
    expect(find.text('M'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signale une liste de présences invalide', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: EnfantsPage(api: _InvalidPresenceApi())),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nadia'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Présence'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Liste de présences invalide'), findsOneWidget);
    expect(find.text('Réessayer'), findsOneWidget);
  });
}
