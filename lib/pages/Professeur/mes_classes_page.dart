import 'package:flutter/material.dart';

class MesClassesPage extends StatelessWidget {
  const MesClassesPage({
    super.key,
    required this.schedule,
    required this.schoolName,
  });

  final List<Map<String, dynamic>> schedule;
  final String schoolName;

  static const Color primary = Color(0xff25324B);
  static const Color accent = Color(0xff7256D9);
  static const Color background = Color(0xffF5F7FB);

  String _text(dynamic value) {
    if (value == null) return '';

    if (value is Map) {
      return (value['nom'] ?? value['libelle'] ?? value['name'] ?? '')
          .toString();
    }

    return value.toString();
  }

  int _classOrder(String classe) {
    final value = classe
        .toLowerCase()
        .replaceAll('è', 'e')
        .replaceAll('é', 'e')
        .replaceAll(' ', '')
        .replaceAll('-', '');

    // Classes de base
    if (value.startsWith('7')) return 1;
    if (value.startsWith('8')) return 2;

    // Classes des humanités
    if (value.contains('1') && value.contains('hum')) return 3;
    if (value.contains('2') && value.contains('hum')) return 4;
    if (value.contains('3') && value.contains('hum')) return 5;
    if (value.contains('4') && value.contains('hum')) return 6;

    return 100;
  }

  Map<String, List<String>> _groupClasses() {
    final Map<String, Set<String>> grouped = {};

    for (final item in schedule) {
      final classe = _text(item['classe']).trim();
      final cours = _text(item['cours']).trim();

      if (classe.isEmpty || cours.isEmpty) continue;

      grouped.putIfAbsent(classe, () => <String>{});
      grouped[classe]!.add(cours);
    }

    final result = <String, List<String>>{};

    final classes = grouped.keys.toList()
      ..sort((a, b) {
        final orderA = _classOrder(a);
        final orderB = _classOrder(b);

        if (orderA != orderB) {
          return orderA.compareTo(orderB);
        }

        return a.compareTo(b);
      });

    for (final classe in classes) {
      final cours = grouped[classe]!.toList()..sort();
      result[classe] = cours;
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    final classes = _groupClasses();

    final totalCours = classes.values.fold<int>(
      0,
      (total, cours) => total + cours.length,
    );

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Mes classes',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: primary,
        elevation: 0,
        centerTitle: false,
      ),
      body: classes.isEmpty
          ? _emptyState()
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                _schoolCard(),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Classes attribuées',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: primary,
                        ),
                      ),
                    ),
                    Text(
                      '${classes.length} classe(s)',
                      style: const TextStyle(
                        color: Color(0xff667085),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...classes.entries.map(
                  (entry) => _classCard(
                    entry.key,
                    entry.value,
                  ),
                ),
                const SizedBox(height: 18),
                _summaryCard(
                  totalClasses: classes.length,
                  totalCours: totalCours,
                ),
              ],
            ),
    );
  }

  Widget _schoolCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ÉTABLISSEMENT',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  schoolName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _classCard(String classe, List<String> cours) {
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xffE9EDF4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withOpacity(.10),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    classe,
                    style: const TextStyle(
                      color: primary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xffEEF2FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${cours.length} cours',
                    style: const TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(
            height: 1,
            color: Color(0xffEEF0F4),
          ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'COURS ATTRIBUÉS',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: .8,
                    fontWeight: FontWeight.w700,
                    color: Color(0xff98A2B3),
                  ),
                ),
                const SizedBox(height: 12),
                ...cours.map(
                  (nomCours) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.menu_book_rounded,
                          size: 17,
                          color: accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            nomCours,
                            style: const TextStyle(
                              color: Color(0xff344054),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 16,
                          color: Color(0xff13A66B),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard({
    required int totalClasses,
    required int totalCours,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xffEDEAFF),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.analytics_rounded,
            color: accent,
            size: 26,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Récapitulatif',
                  style: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$totalClasses classe(s) • $totalCours cours attribué(s)',
                  style: const TextStyle(
                    color: Color(0xff667085),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.groups_outlined,
              size: 65,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucune classe attribuée',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Les classes et les cours qui vous seront '
              'attribués apparaîtront ici.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xff667085),
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
