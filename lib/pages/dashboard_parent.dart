import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import '../models/user.dart';
import '../service/session_service.dart';
import 'dashboard_shell.dart';

const _parentColor = Color(0xff7B4DD8);

class DashboardParent extends StatefulWidget {
  const DashboardParent({super.key});

  @override
  State<DashboardParent> createState() => _DashboardParentState();
}

class _DashboardParentState extends State<DashboardParent> {
  final _api = MobileApi();
  late Future<_ParentData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_ParentData> _load() async {
    final results = await Future.wait<dynamic>([
      const SessionService().currentUser(),
      _api.parentProfile(),
    ]);
    return _ParentData(
      results[0] as AppUser?,
      results[1] as Map<String, dynamic>,
    );
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() => _future = request);
    await request;
  }

  void _openChild(Map<String, dynamic> child) {
    final id = int.tryParse(child['id']?.toString() ?? '');
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Identifiant de l’élève invalide.')),
      );
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _ChildDetailsPage(child: child, childId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => DashboardShell(
        title: 'Espace parent',
        color: _parentColor,
        child: FutureBuilder<_ParentData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: _parentColor),
              );
            }
            if (snapshot.hasError) {
              return DashboardError(
                message: snapshot.error.toString(),
                retry: () => setState(() => _future = _load()),
              );
            }

            final data = snapshot.data!;
            final parent = _record(data.profile, 'parent');
            final children =
                dashboardRecords(data.profile, ['enfants', 'eleves']);
            final parentName = _fullName(parent);

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  DashboardHeader(
                    user: data.user,
                    title: 'Suivi de mes enfants',
                    subtitle: parentName.isEmpty
                        ? 'Profil parent et dossiers scolaires'
                        : 'Bonjour, $parentName',
                    color: _parentColor,
                    icon: Icons.family_restroom_rounded,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: DashboardMetric(
                            label: 'Enfants',
                            value: dashboardText(
                              data.profile,
                              ['nombreEnfants'],
                              fallback: '${children.length}',
                            ),
                            icon: Icons.child_care_rounded,
                            color: _parentColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DashboardMetric(
                            label: 'Téléphone',
                            value: dashboardText(
                              parent,
                              ['telephone'],
                              fallback: 'Non renseigné',
                            ),
                            icon: Icons.phone_rounded,
                            color: const Color(0xff16A9D6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 17, 20, 4),
                    child: Text(
                      [
                        dashboardText(parent, ['email'], fallback: ''),
                        dashboardText(parent, ['adresse'], fallback: ''),
                        dashboardText(parent, ['profession'], fallback: ''),
                      ].where((value) => value.isNotEmpty).join(' • '),
                      style: const TextStyle(
                        color: Color(0xff667085),
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const _ParentSection(title: 'Mes enfants'),
                  ...children.map(
                    (child) => _ChildCard(
                      child: child,
                      onTap: () => _openChild(child),
                    ),
                  ),
                  if (children.isEmpty)
                    const _EmptyParent(
                      'Aucun enfant n’est associé à ce compte.',
                    ),
                ],
              ),
            );
          },
        ),
      );
}

class _ParentData {
  const _ParentData(this.user, this.profile);

  final AppUser? user;
  final Map<String, dynamic> profile;
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.child, required this.onTap});

  final Map<String, dynamic> child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = _fullName(child);
    final school = _record(child, 'ecole');
    final classroom = _record(child, 'classe');
    final details = [
      dashboardText(classroom, ['nom'], fallback: ''),
      dashboardText(child, ['option'], fallback: ''),
      dashboardText(school, ['nom'], fallback: ''),
    ].where((value) => value.isNotEmpty).join(' • ');
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        leading: CircleAvatar(
          backgroundColor: const Color(0xffEEE8FF),
          foregroundColor: _parentColor,
          child: Text(name.isEmpty ? 'É' : name.characters.first.toUpperCase()),
        ),
        title: Text(
          name.isEmpty ? 'Élève' : name,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          details.isEmpty
              ? dashboardText(child, ['matricule'], fallback: 'Dossier scolaire')
              : details,
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}

class _ChildDetailsPage extends StatefulWidget {
  const _ChildDetailsPage({required this.child, required this.childId});

  final Map<String, dynamic> child;
  final int childId;

  @override
  State<_ChildDetailsPage> createState() => _ChildDetailsPageState();
}

class _ChildDetailsPageState extends State<_ChildDetailsPage> {
  final _api = MobileApi();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.parentChild(widget.childId);
  }

  Future<void> _refresh() async {
    final request = _api.parentChild(widget.childId);
    setState(() => _future = request);
    await request;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffF5F7FB),
        appBar: AppBar(
          title: const Text('Dossier scolaire'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff172033),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: _parentColor),
              );
            }
            if (snapshot.hasError) {
              return DashboardError(
                message: snapshot.error.toString(),
                retry: () => setState(
                  () => _future = _api.parentChild(widget.childId),
                ),
              );
            }

            final dossier = snapshot.data!;
            final child = _record(dossier, 'eleve');
            final timetable = dashboardRecords(
              dossier,
              ['emploiDuTemps', 'creneaux'],
            );
            final attendance = dashboardRecords(
              dossier,
              ['presences', 'présences'],
            );
            final grades = dashboardRecords(dossier, ['notes']);
            final name = _fullName(child).isEmpty
                ? _fullName(widget.child)
                : _fullName(child);

            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  DashboardHeader(
                    user: null,
                    title: name.isEmpty ? 'Profil de l’élève' : name,
                    subtitle: [
                      dashboardText(
                        _record(child, 'classe'),
                        ['nom'],
                        fallback: dashboardText(child, ['classe'], fallback: ''),
                      ),
                      dashboardText(child, ['matricule'], fallback: ''),
                    ].where((value) => value.isNotEmpty).join(' • '),
                    color: _parentColor,
                    icon: Icons.school_rounded,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: DashboardMetric(
                            label: 'Cours',
                            value: '${timetable.length}',
                            icon: Icons.calendar_month_rounded,
                            color: const Color(0xff3498DB),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DashboardMetric(
                            label: 'Présences',
                            value: '${attendance.length}',
                            icon: Icons.event_available_rounded,
                            color: const Color(0xff16A9D6),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DashboardMetric(
                            label: 'Notes',
                            value: '${grades.length}',
                            icon: Icons.grade_rounded,
                            color: _parentColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const _ParentSection(title: 'Emploi du temps'),
                  ...timetable.map((slot) => _ChildScheduleCard(slot: slot)),
                  if (timetable.isEmpty)
                    const _EmptyParent('Aucun créneau disponible.'),
                  const _ParentSection(title: 'Présences validées'),
                  ...attendance.take(20).map(
                        (presence) => _ChildPresenceCard(item: presence),
                      ),
                  if (attendance.isEmpty)
                    const _EmptyParent('Aucune présence validée disponible.'),
                  const _ParentSection(title: 'Notes validées'),
                  ...grades.map((grade) => _ChildGradeCard(item: grade)),
                  if (grades.isEmpty)
                    const _EmptyParent('Aucune note validée disponible.'),
                ],
              ),
            );
          },
        ),
      );
}

class _ChildScheduleCard extends StatelessWidget {
  const _ChildScheduleCard({required this.slot});

  final Map<String, dynamic> slot;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: ListTile(
          leading: const Icon(Icons.menu_book_rounded, color: _parentColor),
          title: Text(
            dashboardText(slot, ['cours', 'matiere'], fallback: 'Cours'),
          ),
          subtitle: Text(
            '${dashboardText(slot, ['jour'])} • '
            '${dashboardText(slot, ['heureDebut'])} – '
            '${dashboardText(slot, ['heureFin'])}'
            '${dashboardText(slot, ['professeur'], fallback: '').isEmpty ? '' : ' • ${dashboardText(slot, ['professeur'])}'}',
          ),
          trailing: Text(
            dashboardText(slot, ['classe'], fallback: ''),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      );
}

class _ChildPresenceCard extends StatelessWidget {
  const _ChildPresenceCard({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final status = dashboardText(item, ['statut'], fallback: '—');
    final color = status.toLowerCase().contains('absent')
        ? const Color(0xffD04B4B)
        : status.toLowerCase().contains('présent') ||
                status.toLowerCase().contains('present')
            ? const Color(0xff159A6B)
            : const Color(0xffD99018);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: ListTile(
        leading: Icon(Icons.event_available_rounded, color: color),
        title: Text(dashboardText(item, ['date'])),
        subtitle: Text(
          [
            dashboardText(item, ['heureArrivee'], fallback: ''),
            dashboardText(item, ['observation'], fallback: ''),
          ].where((value) => value.isNotEmpty).join(' • '),
        ),
        trailing: Text(
          status,
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _ChildGradeCard extends StatelessWidget {
  const _ChildGradeCard({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        child: ListTile(
          leading: const Icon(Icons.grade_rounded, color: _parentColor),
          title: Text(
            dashboardText(item, ['evaluation'], fallback: 'Évaluation'),
          ),
          subtitle: Text(dashboardText(item, ['cours'], fallback: 'Cours')),
          trailing: Text(
            '${dashboardText(item, ['cote'])}/${dashboardText(item, ['bareme'])}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      );
}

class _ParentSection extends StatelessWidget {
  const _ParentSection({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 9),
        child: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      );
}

class _EmptyParent extends StatelessWidget {
  const _EmptyParent(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(22),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xff667085)),
        ),
      );
}

Map<String, dynamic> _record(Map<String, dynamic> parent, String key) {
  final value = parent[key];
  return value is Map ? Map<String, dynamic>.from(value) : const {};
}

String _fullName(Map<String, dynamic> data) {
  final provided = dashboardText(
    data,
    ['nomComplet', 'fullName', 'name'],
    fallback: '',
  );
  if (provided.isNotEmpty) return provided;
  return [
    data['nom'],
    data['postnom'],
    data['prenom'],
  ].where((part) => part != null && part.toString().trim().isNotEmpty).join(' ');
}
