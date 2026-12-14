import 'package:flutter/material.dart';

import '../Admin/admin_style.dart';

const _months = [
  'Janvier',
  'Février',
  'Mars',
  'Avril',
  'Mai',
  'Juin',
  'Juillet',
  'Août',
  'Septembre',
  'Octobre',
  'Novembre',
  'Décembre',
];

String presenceMonthLabel(DateTime month) =>
    '${_months[month.month - 1]} ${month.year}';

class PresenceDay {
  const PresenceDay({
    required this.date,
    required this.status,
    required this.observation,
    required this.arrival,
    required this.departure,
  });

  final DateTime date;
  final String status;
  final String observation;
  final String arrival;
  final String departure;

  String get normalizedStatus => status.toLowerCase().trim();
  bool get isPresent =>
      normalizedStatus == 'present' || normalizedStatus == 'présent';
  bool get isAbsent =>
      normalizedStatus == 'absent' || normalizedStatus == 'absente';
  bool get isLate => normalizedStatus == 'retard';

  factory PresenceDay.fromMap(Map<String, dynamic> item) {
    final rawDate = item['date'];
    if (rawDate is! String ||
        !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(rawDate)) {
      throw const FormatException('Date de présence invalide.');
    }
    final date = DateTime.tryParse(rawDate);
    if (date == null ||
        '${date.year.toString().padLeft(4, '0')}-'
                '${date.month.toString().padLeft(2, '0')}-'
                '${date.day.toString().padLeft(2, '0')}' !=
            rawDate) {
      throw const FormatException('Date de présence invalide.');
    }
    final status = item['statut'];
    if (status is! String || status.trim().isEmpty) {
      throw const FormatException('Statut de présence invalide.');
    }
    String readText(String key) {
      final value = item[key];
      if (value == null) return '';
      if (value is! String) {
        throw FormatException('Champ $key de présence invalide.');
      }
      return value.trim();
    }

    return PresenceDay(
      date: date,
      status: status,
      observation: readText('observation'),
      arrival: readText('heureArrivee'),
      departure: readText('heureDepart'),
    );
  }
}

class PresenceMonth {
  PresenceMonth({
    required List<Map<String, dynamic>> records,
    required DateTime month,
    required DateTime today,
  })  : month = DateTime(month.year, month.month),
        today = DateTime(today.year, today.month, today.day) {
    for (final record in records) {
      final day = PresenceDay.fromMap(record);
      if (day.date.year != month.year || day.date.month != month.month) {
        continue;
      }
      if (days.containsKey(day.date.day)) {
        throw const FormatException('Plusieurs présences pour la même date.');
      }
      days[day.date.day] = day;
    }
  }

  final DateTime month;
  final DateTime today;
  final Map<int, PresenceDay> days = {};

  int get daysInMonth => DateTime(month.year, month.month + 1, 0).day;

  int get elapsedDays {
    if (month.isAfter(DateTime(today.year, today.month))) return 0;
    if (month.year == today.year && month.month == today.month) return today.day;
    return daysInMonth;
  }

  Iterable<PresenceDay> get elapsedRecords =>
      days.values.where((day) => day.date.day <= elapsedDays);

  int get present => elapsedRecords.where((day) => day.isPresent).length;
  int get absent => elapsedRecords.where((day) => day.isAbsent).length;
  int get withReason => elapsedRecords
      .where((day) => day.isAbsent && day.observation.isNotEmpty)
      .length;
  int get late => elapsedRecords.where((day) => day.isLate).length;
}

class PresenceSummary extends StatelessWidget {
  const PresenceSummary({super.key, required this.month});

  final PresenceMonth month;

  @override
  Widget build(BuildContext context) {
    final reasons = month.elapsedRecords
        .where((day) => day.isAbsent && day.observation.isNotEmpty)
        .map((day) => day.observation)
        .toSet()
        .join(', ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminStyle.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Résumé · ${presenceMonthLabel(month.month)}',
            style: const TextStyle(
              color: AdminStyle.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${month.elapsedDays} jour(s) écoulé(s) · '
            '${month.elapsedRecords.length} jour(s) renseigné(s)',
            style: const TextStyle(color: AdminStyle.muted, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 20,
            runSpacing: 12,
            children: [
              _SummaryValue(label: 'Présences', value: '${month.present}'),
              _SummaryValue(label: 'Absences', value: '${month.absent}'),
              _SummaryValue(label: 'Avec motif', value: '${month.withReason}'),
              _SummaryValue(label: 'Retards', value: '${month.late}'),
            ],
          ),
          if (reasons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Motifs : $reasons',
                style: const TextStyle(color: AdminStyle.muted, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _SummaryValue extends StatelessWidget {
  const _SummaryValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: const TextStyle(
                  color: AdminStyle.primary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700)),
          Text(label,
              style: const TextStyle(color: AdminStyle.muted, fontSize: 12)),
        ],
      );
}

class PresenceCalendar extends StatelessWidget {
  const PresenceCalendar({super.key, required this.month});

  final PresenceMonth month;

  @override
  Widget build(BuildContext context) {
    final offset = month.month.weekday - 1;
    final weekCount = (offset + month.daysInMonth + 6) ~/ 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Faites défiler le tableau horizontalement.',
          style: TextStyle(color: AdminStyle.muted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Table(
            defaultColumnWidth: const FixedColumnWidth(110),
            border: TableBorder.all(color: AdminStyle.border),
            children: [
              TableRow(
                decoration: const BoxDecoration(color: AdminStyle.tint),
                children: [
                  for (final name in [
                    'Lundi',
                    'Mardi',
                    'Mercredi',
                    'Jeudi',
                    'Vendredi',
                    'Samedi',
                    'Dimanche'
                  ])
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(name,
                          style: const TextStyle(
                              color: AdminStyle.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12)),
                    ),
                ],
              ),
              for (var week = 0; week < weekCount; week++)
                TableRow(
                  decoration: const BoxDecoration(color: Colors.white),
                  children: [
                    for (var weekday = 0; weekday < 7; weekday++)
                      _PresenceCell(
                        day: week * 7 + weekday - offset + 1,
                        month: month,
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Oui : présent · Non : absent · M : absence avec motif · '
          'R : retard · — : non renseigné',
          style: TextStyle(color: AdminStyle.muted, fontSize: 12),
        ),
      ],
    );
  }
}

class PresenceArrivals extends StatelessWidget {
  const PresenceArrivals({super.key, required this.month});

  final PresenceMonth month;

  @override
  Widget build(BuildContext context) {
    final arrivals = month.elapsedRecords
        .where((day) => day.arrival.isNotEmpty)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Heures d’arrivée',
            style: TextStyle(
              color: AdminStyle.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            )),
        const SizedBox(height: 8),
        if (arrivals.isEmpty)
          const Text('Aucune heure d’arrivée renseignée pour ce mois.',
              style: TextStyle(color: AdminStyle.muted, fontSize: 12))
        else
          for (final day in arrivals)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                '${day.date.day.toString().padLeft(2, '0')} '
                '${_months[day.date.month - 1]} : ${day.arrival}'
                '${day.isLate ? ' · Retard' : ''}',
                style: const TextStyle(color: AdminStyle.text, fontSize: 13),
              ),
            ),
      ],
    );
  }
}

class _PresenceCell extends StatelessWidget {
  const _PresenceCell({required this.day, required this.month});

  final int day;
  final PresenceMonth month;

  @override
  Widget build(BuildContext context) {
    if (day < 1 || day > month.daysInMonth) return const SizedBox(height: 84);
    final record = month.days[day];
    final String label;
    if (record == null) {
      label = '—';
    } else if (record.isPresent) {
      label = 'Oui';
    } else if (record.isAbsent) {
      label = record.observation.isEmpty ? 'Non' : 'M';
    } else if (record.isLate) {
      label = 'R';
    } else {
      label = record.status;
    }
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(day.toString().padLeft(2, '0'),
              style: const TextStyle(
                  color: AdminStyle.text, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                color: record?.isPresent == true
                    ? const Color(0xff28774D)
                    : AdminStyle.text,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              )),
          if (record != null && record.arrival.isNotEmpty)
            Text('Arrivée : ${record.arrival}',
                style: const TextStyle(fontSize: 11)),
          if (record != null && record.departure.isNotEmpty)
            Text('Départ : ${record.departure}',
                style: const TextStyle(fontSize: 11)),
          if (record != null && record.observation.isNotEmpty)
            Text(record.observation,
                style: const TextStyle(fontSize: 11, color: AdminStyle.muted)),
        ],
      ),
    );
  }
}
