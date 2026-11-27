import 'package:flutter/material.dart';

import '../../api/mobile_api.dart';
import '../dashboard_shell.dart';

// ======================================================
// THÈME PARENT — encre, papier, une seule accentuation
// ======================================================

const _ink = Color(0xff1C1B19);
const _inkSoft = Color(0xff6B6762);
const _paper = Color(0xffF6F5F3);
const _line = Color(0xffE7E4DF);
const _card = Colors.white;

// ======================================================
// PAGE : MES ENFANTS
// ======================================================

class EnfantsPage extends StatefulWidget {
  const EnfantsPage({super.key, this.api});

  final MobileApi? api;

  @override
  State<EnfantsPage> createState() => _EnfantsPageState();
}

class _EnfantsPageState extends State<EnfantsPage> {
  late final MobileApi _api = widget.api ?? MobileApi();

  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() {
    return _api.parentProfile();
  }

  Future<void> _refresh() async {
    final request = _load();

    if (!mounted) return;

    setState(() {
      _future = request;
    });

    try {
      await request;
    } catch (_) {
      // L'erreur est affichée par le FutureBuilder.
    }
  }

  void _openChild(Map<String, dynamic> child) {
    final id = int.tryParse(child['id']?.toString() ?? '');

    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Identifiant de l’élève invalide.'),
        ),
      );
      return;
    }

    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _ChildDetailsPage(
          child: child,
          childId: id,
          api: _api,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(
              color: _ink,
              strokeWidth: 1.6,
            ),
          );
        }

        if (snapshot.hasError) {
          return DashboardError(
            message: snapshot.error.toString(),
            retry: _refresh,
          );
        }

        final data = snapshot.data ?? {};

        final children = dashboardRecords(
          data,
          ['enfants', 'eleves'],
        );

        final countLabel = children.length == 1
            ? '1 élève associé à votre compte'
            : '${children.length} élèves associés à votre compte';

        return RefreshIndicator(
          color: _ink,
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              const SizedBox(height: 12),
              const Text(
                'Mes enfants',
                style: TextStyle(
                  color: _ink,
                  fontSize: 28,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                countLabel,
                style: const TextStyle(
                  color: _inkSoft,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              if (children.isEmpty)
                const _EmptyChildren()
              else
                ...children.map(
                  (child) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ChildCard(
                      child: child,
                      onTap: () => _openChild(child),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              const Text(
                'Touchez un élève pour ouvrir son dossier, ses présences et son horaire.',
                style: TextStyle(
                  color: _inkSoft,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ======================================================
// CARTE D'UN ENFANT
// ======================================================

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.child,
    required this.onTap,
  });

  final Map<String, dynamic> child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = _fullName(child);
    final school = _record(child, 'ecole');
    final classroom = _record(child, 'classe');

    final className = dashboardText(
      classroom,
      ['nom'],
      fallback: dashboardText(
        child,
        ['classe'],
        fallback: 'Classe non renseignée',
      ),
    );

    final schoolName = dashboardText(
      school,
      ['nom'],
      fallback: 'École non renseignée',
    );

    final option = dashboardText(
      child,
      ['option'],
      fallback: '',
    );

    final matricule = dashboardText(
      child,
      ['matricule'],
      fallback: '',
    );

    final displayName = name.isEmpty ? 'Élève' : name;
    final initial = displayName.trim().characters.first.toUpperCase();

    final classLine = option.isEmpty ? className : '$className · $option';

    return Material(
      color: _card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _line),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _paper,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _line),
                  ),
                  child: Text(
                    initial,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        classLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        matricule.isNotEmpty
                            ? '$schoolName · $matricule'
                            : schoolName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _inkSoft,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xffB7B3AD),
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ======================================================
// AUCUN ENFANT
// ======================================================

class _EmptyChildren extends StatelessWidget {
  const _EmptyChildren();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.family_restroom_outlined,
            size: 28,
            color: Color(0xffA8A49E),
          ),
          SizedBox(height: 14),
          Text(
            'Aucun enfant associé',
            style: TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Aucun dossier scolaire n’est actuellement associé à votre compte parent.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _inkSoft,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// DOSSIER SCOLAIRE
// ======================================================

class _ChildDetailsPage extends StatefulWidget {
  const _ChildDetailsPage({
    required this.child,
    required this.childId,
    required this.api,
  });

  final Map<String, dynamic> child;
  final int childId;
  final MobileApi api;

  @override
  State<_ChildDetailsPage> createState() => _ChildDetailsPageState();
}

class _ChildDetailsPageState extends State<_ChildDetailsPage> {
  late Future<Map<String, dynamic>> _future;

  int _selectedTab = 2;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() {
    return widget.api.parentChild(widget.childId);
  }

  Future<void> _refresh() async {
    final request = _load();

    if (!mounted) return;

    setState(() {
      _future = request;
    });

    try {
      await request;
    } catch (_) {
      // L'erreur est affichée dans le FutureBuilder.
    }
  }

  Widget _refreshableList(List<Widget> children) {
    return RefreshIndicator(
      color: _ink,
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: children,
      ),
    );
  }

  Widget _buildBulletin() {
    return _refreshableList([
      const _ParentSection(
        title: 'Bulletin',
      ),
      const _ParentEmpty(
        icon: Icons.description_outlined,
        title: 'Bulletin indisponible',
        message:
            'La consultation sera disponible après la mise en place de la publication des bulletins.',
      ),
    ]);
  }

  Widget _buildPresences(
    List<Map<String, dynamic>> attendance,
  ) {
    return _refreshableList([
      const _ParentSection(
        title: 'Présences',
      ),
      if (attendance.isEmpty)
        const _ParentEmpty(
          icon: Icons.event_available_outlined,
          title: 'Aucune présence',
          message: 'Aucune présence validée disponible pour cet élève.',
        )
      else ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(
            attendance.length == 1
                ? '1 enregistrement'
                : '${attendance.length} enregistrements',
            style: const TextStyle(
              color: _inkSoft,
              fontSize: 13,
            ),
          ),
        ),
        ...attendance.map(
          (presence) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _ChildPresenceCard(item: presence),
          ),
        ),
      ],
    ]);
  }

  Widget _buildHoraire(
    List<Map<String, dynamic>> timetable,
    String classroom,
  ) {
    return _refreshableList([
      const _ParentSection(
        title: 'Horaire',
      ),
      if (timetable.isEmpty)
        const _ParentEmpty(
          icon: Icons.calendar_month_outlined,
          title: 'Aucun cours disponible',
          message: 'Aucun créneau horaire n’est disponible pour cet élève.',
        )
      else
        _ChildWeeklySchedule(
          schedule: timetable,
          classroom: classroom,
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _paper,
      appBar: AppBar(
        title: const Text(
          'Dossier',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            letterSpacing: -0.2,
          ),
        ),
        backgroundColor: _paper,
        foregroundColor: _ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: _paper,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: _ink,
                strokeWidth: 1.6,
              ),
            );
          }

          if (snapshot.hasError) {
            return DashboardError(
              message: snapshot.error.toString(),
              retry: _refresh,
            );
          }

          final dossier = snapshot.data ?? {};

          final child = _record(dossier, 'eleve');

          final timetable = dashboardRecords(
            dossier,
            ['emploiDuTemps', 'creneaux'],
          );

          final attendance = dashboardRecords(
            dossier,
            ['presences', 'présences'],
          );

          final childName = _fullName(child);
          final name = childName.isNotEmpty
              ? childName
              : _fullName(widget.child);

          final classroom = _record(child, 'classe');
          final school = _record(child, 'ecole');

          final classroomName = dashboardText(
            classroom,
            ['nom', 'libelle', 'name'],
            fallback: dashboardText(
              child,
              ['classe'],
              fallback: 'Non renseignée',
            ),
          );

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: _StudentHeader(
                  name: name.isEmpty ? 'Profil de l’élève' : name,
                  classroom: classroomName,
                  school: dashboardText(
                    school,
                    ['nom'],
                    fallback: 'Établissement non renseigné',
                  ),
                  matricule: dashboardText(
                    child,
                    ['matricule'],
                    fallback: '—',
                  ),
                  option: dashboardText(
                    child,
                    ['option'],
                    fallback: '—',
                  ),
                  birth: dashboardText(
                    child,
                    ['dateNaissance'],
                    fallback: '—',
                  ),
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _selectedTab,
                  children: [
                    _buildBulletin(),
                    _buildPresences(attendance),
                    _buildHoraire(
                      timetable,
                      classroomName,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: _card,
          border: Border(top: BorderSide(color: _line)),
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _selectedTab,
            onTap: (index) {
              setState(() {
                _selectedTab = index;
              });
            },
            backgroundColor: _card,
            selectedItemColor: _ink,
            unselectedItemColor: const Color(0xffA39F99),
            selectedFontSize: 12,
            unselectedFontSize: 12,
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
            unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500),
            type: BottomNavigationBarType.fixed,
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                icon: Icon(Icons.description_outlined),
                activeIcon: Icon(Icons.description_rounded),
                label: 'Bulletin',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.event_available_outlined),
                activeIcon: Icon(Icons.event_available_rounded),
                label: 'Présence',
              ),
              BottomNavigationBarItem(
                icon: Icon(Icons.calendar_month_outlined),
                activeIcon: Icon(Icons.calendar_month_rounded),
                label: 'Horaire',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StudentHeader extends StatelessWidget {
  const _StudentHeader({
    required this.name,
    required this.classroom,
    required this.school,
    required this.matricule,
    required this.option,
    required this.birth,
  });

  final String name;
  final String classroom;
  final String school;
  final String matricule;
  final String option;
  final String birth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontSize: 20,
              height: 1.2,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            classroom,
            style: const TextStyle(
              color: _ink,
              fontSize: 14,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            school,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _inkSoft,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: _line),
          ),
          Row(
            children: [
              Expanded(
                child: _Meta(
                  label: 'Matricule',
                  value: matricule,
                ),
              ),
              Expanded(
                child: _Meta(
                  label: 'Option',
                  value: option,
                ),
              ),
              Expanded(
                child: _Meta(
                  label: 'Naissance',
                  value: birth,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: _inkSoft,
            fontSize: 10,
            letterSpacing: 0.6,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: _ink,
            fontSize: 12.5,
            height: 1.25,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

// ======================================================
// EMPLOI DU TEMPS HEBDOMADAIRE
// ======================================================

class _ChildWeeklySchedule extends StatelessWidget {
  const _ChildWeeklySchedule({
    required this.schedule,
    required this.classroom,
  });

  final List<Map<String, dynamic>> schedule;
  final String classroom;

  static const List<String> jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  String _value(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];

      if (value == null) continue;

      if (value is Map) {
        final name = value['nom'] ??
            value['libelle'] ??
            value['name'] ??
            value['titre'];

        if (name != null && name.toString().trim().isNotEmpty) {
          return name.toString().trim();
        }

        continue;
      }

      final result = value.toString().trim();

      if (result.isNotEmpty) return result;
    }

    return '';
  }

  String _normalizeDay(String value) {
    final normalized = value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp('[éèêë]'), 'e')
        .replaceAll(RegExp('[àâ]'), 'a')
        .replaceAll(RegExp('[îï]'), 'i')
        .replaceAll(RegExp('[ô]'), 'o')
        .replaceAll(RegExp('[ùû]'), 'u')
        .replaceAll('ç', 'c');

    for (final jour in jours) {
      if (jour.toLowerCase() == normalized) {
        return jour;
      }
    }

    return '';
  }

  int _minutes(String value) {
    final parts = value.split(':');

    if (parts.length < 2) return 0;

    final hours = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;

    return hours * 60 + minutes;
  }

  Map<String, Map<String, List<Map<String, String>>>> _buildPlanning() {
    final planning = <String, Map<String, List<Map<String, String>>>>{};

    for (final slot in schedule) {
      final day = _normalizeDay(
        _value(slot, ['jour']),
      );

      final start = _value(
        slot,
        ['heureDebut', 'heure_debut'],
      );

      final end = _value(
        slot,
        ['heureFin', 'heure_fin'],
      );

      final course = _value(
        slot,
        ['cours', 'matiere', 'matière'],
      );

      final slotClass = _value(
        slot,
        ['classe'],
      );

      final titulaire = _value(
        slot,
        ['titulaire', 'professeur', 'enseignant'],
      );

      final status = _value(
        slot,
        ['statut'],
      );

      if (day.isEmpty || start.isEmpty || end.isEmpty) {
        continue;
      }

      final hour = '$start - $end';

      planning.putIfAbsent(day, () => {});
      planning[day]!.putIfAbsent(hour, () => []);

      planning[day]![hour]!.add({
        'cours': course.isEmpty ? 'Cours' : course,
        'classe': slotClass.isEmpty ? classroom : slotClass,
        'titulaire': titulaire,
        'statut': status,
      });
    }

    return planning;
  }

  @override
  Widget build(BuildContext context) {
    final planning = _buildPlanning();

    final hours = <String>{};

    for (final dayPlanning in planning.values) {
      hours.addAll(dayPlanning.keys);
    }

    final sortedHours = hours.toList()
      ..sort((a, b) {
        return _minutes(a.split(' - ').first)
            .compareTo(_minutes(b.split(' - ').first));
      });

    if (sortedHours.isEmpty || planning.isEmpty) {
      return const _ParentEmpty(
        icon: Icons.calendar_month_outlined,
        title: 'Emploi du temps indisponible',
        message:
            'Les informations des créneaux horaires ne sont pas suffisamment complètes pour afficher le planning.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Les cases vides sont des créneaux libres.',
          style: TextStyle(
            fontSize: 12.5,
            color: _inkSoft,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _line),
            ),
            clipBehavior: Clip.antiAlias,
            child: Table(
              defaultColumnWidth: const FixedColumnWidth(112),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: const TableBorder(
                horizontalInside: BorderSide(color: _line),
                verticalInside: BorderSide(color: _line),
              ),
              children: [
                TableRow(
                  decoration: const BoxDecoration(
                    color: Color(0xffF1F0ED),
                  ),
                  children: [
                    _header('Heure'),
                    ...jours.map(_header),
                  ],
                ),
                ...sortedHours.map((hour) {
                  return TableRow(
                    children: [
                      _hourCell(hour),
                      ...jours.map((day) {
                        final slots = planning[day]?[hour] ?? [];

                        if (slots.isEmpty) {
                          return _emptyCell();
                        }

                        return _courseCell(slots);
                      }),
                    ],
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _header(String title) {
    return Container(
      height: 40,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: _ink,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _hourCell(String hour) {
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.all(8),
      color: const Color(0xffFAF9F7),
      alignment: Alignment.center,
      child: Text(
        hour.replaceAll(' - ', '\n'),
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: _ink,
        ),
      ),
    );
  }

  Widget _courseCell(List<Map<String, String>> slots) {
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      color: _card,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: slots.map((slot) {
          final course = slot['cours'] ?? 'Cours';
          final slotClass = slot['classe'] ?? '';
          final titulaire = slot['titulaire'] ?? '';
          final status = slot['statut'] ?? '';

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                    height: 1.25,
                    color: _ink,
                  ),
                ),
                if (slotClass.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    slotClass,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.25,
                      color: _inkSoft,
                    ),
                  ),
                ],
                if (titulaire.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    titulaire,
                    style: const TextStyle(
                      fontSize: 11,
                      height: 1.25,
                      color: _inkSoft,
                    ),
                  ),
                ],
                if (status.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    status,
                    style: const TextStyle(
                      fontSize: 10.5,
                      height: 1.25,
                      color: _inkSoft,
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _emptyCell() {
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      color: const Color(0xffFCFBF9),
    );
  }
}

// ======================================================
// CARTE PRÉSENCE
// ======================================================

class _ChildPresenceCard extends StatelessWidget {
  const _ChildPresenceCard({
    required this.item,
  });

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final status = dashboardText(
      item,
      ['statut'],
      fallback: 'Non renseigné',
    ).trim();

    final normalized = status.toLowerCase();

    final Color mark;

    if (normalized.contains('absent')) {
      mark = const Color(0xff8E3B3B);
    } else if (normalized.contains('présent') ||
        normalized.contains('present')) {
      mark = const Color(0xff3E6B4F);
    } else if (normalized.contains('retard')) {
      mark = const Color(0xff8A6230);
    } else {
      mark = _inkSoft;
    }

    final date = dashboardText(
      item,
      ['date'],
      fallback: 'Date non renseignée',
    );

    final heureArrivee = dashboardText(
      item,
      ['heureArrivee', 'heureArrivée'],
      fallback: '',
    );

    final observation = dashboardText(
      item,
      ['observation', 'remarque'],
      fallback: '',
    );

    final subtitle = [
      if (heureArrivee.isNotEmpty) 'Arrivée $heureArrivee',
      if (observation.isNotEmpty) observation,
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  date,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: _inkSoft,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            status,
            style: TextStyle(
              color: mark,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// TITRE DE SECTION
// ======================================================

class _ParentSection extends StatelessWidget {
  const _ParentSection({
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: _inkSoft,
        ),
      ),
    );
  }
}

// ======================================================
// ÉTAT VIDE
// ======================================================

class _ParentEmpty extends StatelessWidget {
  const _ParentEmpty({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: const Color(0xffB0ACA6),
            size: 24,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _inkSoft,
              fontSize: 13,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

// ======================================================
// UTILITAIRES
// ======================================================

Map<String, dynamic> _record(
  Map<String, dynamic> data,
  String key,
) {
  final value = data[key];

  return value is Map
      ? Map<String, dynamic>.from(value)
      : <String, dynamic>{};
}

String _fullName(Map<String, dynamic> data) {
  final provided = dashboardText(
    data,
    ['nomComplet', 'fullName', 'name'],
    fallback: '',
  );

  if (provided.isNotEmpty) {
    return provided;
  }

  return [
    data['nom'],
    data['postnom'],
    data['prenom'],
  ]
      .where(
        (part) => part != null && part.toString().trim().isNotEmpty,
      )
      .map((part) => part.toString().trim())
      .join(' ');
}
