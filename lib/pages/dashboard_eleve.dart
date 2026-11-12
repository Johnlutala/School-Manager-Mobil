
import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import '../models/user.dart';
import '../service/session_service.dart';
import 'dashboard_shell.dart';
import 'profil_eleve.dart';

const _primary = Color(0xFF4546A5);
const _primaryDark = Color(0xFF30316F);
const _background = Color(0xFFF5F6FA);
const _text = Color(0xFF252641);
const _muted = Color(0xFF85879A);
const _green = Color(0xFF399B7A);
const _orange = Color(0xFFD99A4B);
const _blue = Color(0xFF668BC8);

class DashboardEleve extends StatefulWidget {
  const DashboardEleve({super.key});

  @override
  State<DashboardEleve> createState() => _DashboardEleveState();
}

class _DashboardEleveState extends State<DashboardEleve> {
  final _api = MobileApi();

  late Future<_StudentData> _future;
  int _selectedIndex = 0;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_StudentData> _load() async {
    final results = await Future.wait<dynamic>([
      const SessionService().currentUser(),
      _api.studentProfile(),
    ]);

    return _StudentData(
      results[0] as AppUser?,
      results[1] as Map<String, dynamic>,
    );
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() => _future = request);
    await request;
  }

  void _openFeature(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title sera bientôt disponible.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _openProfile(AppUser? user) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfilElevePage(user: user),
      ),
    );
  }

  void _onNavigation(int index, AppUser? user) {
    if (index == 2) {
      setState(() => _selectedIndex = index);
      _openProfile(user);
      return;
    }

    if (index == 1) {
      setState(() => _selectedIndex = index);
      _openFeature('Notifications');
      return;
    }

    setState(() => _selectedIndex = 0);
  }

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      title: 'Espace élève',
      color: _primary,
      child: Container(
        color: _background,
        child: Column(
          children: [
            Expanded(
              child: FutureBuilder<_StudentData>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: _primary,
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return DashboardError(
                      message: snapshot.error.toString(),
                      retry: () => setState(() => _future = _load()),
                    );
                  }

                  final data = snapshot.data!;

                  final slots = dashboardRecords(
                    data.profile,
                    [
                      'creneaux',
                      'emploiDuTemps',
                      'emploi_du_temps',
                      'cours',
                    ],
                  );

                  final presences = dashboardRecords(
                    data.profile,
                    ['presences', 'présences', 'items'],
                  );
                  final grades = dashboardRecords(data.profile, ['notes']);

                  final features = _features.where((feature) {
                    return feature.title
                        .toLowerCase()
                        .contains(_search.trim().toLowerCase());
                  }).toList();

                  final upcoming =
                      List<Map<String, dynamic>>.from(slots)
                        ..sort((a, b) {
                          final dayA =
                              _dayIndex(dashboardText(a, ['jour']));
                          final dayB =
                              _dayIndex(dashboardText(b, ['jour']));

                          if (dayA != dayB) {
                            return dayA.compareTo(dayB);
                          }

                          return dashboardText(
                            a,
                            ['heureDebut', 'heure_debut', 'debut'],
                            fallback: '23:59',
                          ).compareTo(
                            dashboardText(
                              b,
                              ['heureDebut', 'heure_debut', 'debut'],
                              fallback: '23:59',
                            ),
                          );
                        });

                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.zero,
                      children: [
                        _WelcomeHeader(
                          user: data.user,
                          onNotification: () =>
                              _onNavigation(1, data.user),
                          onProfile: () => _openProfile(data.user),
                        ),

                        const SizedBox(height: 20),

                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Que souhaitez-vous consulter ?',
                                style: TextStyle(
                                  color: _text,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                onChanged: (value) {
                                  setState(() => _search = value);
                                },
                                decoration: InputDecoration(
                                  hintText: 'Rechercher une rubrique...',
                                  hintStyle: const TextStyle(
                                    color: _muted,
                                    fontSize: 12,
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.search_rounded,
                                    color: _primary,
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding:
                                      const EdgeInsets.symmetric(
                                    vertical: 13,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          child: GridView.builder(
                            shrinkWrap: true,
                            physics:
                                const NeverScrollableScrollPhysics(),
                            itemCount: features.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 9,
                              mainAxisSpacing: 9,
                              childAspectRatio: 0.91,
                            ),
                            itemBuilder: (context, index) {
                              final feature = features[index];

                              return _FeatureCard(
                                feature: feature,
                                onTap: () {
                                  switch (feature.title) {
                                    case 'Profil':
                                      _openProfile(data.user);
                                      break;
                                    case 'Présences':
                                      _showPresences(presences);
                                      break;
                                    case 'Emploi du temps':
                                      _openSchedule(slots);
                                      break;
                                    case 'Notes':
                                      _showGrades(grades);
                                      break;
                                    default:
                                      _openFeature(feature.title);
                                  }
                                },
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 24),

                        _SectionHeading(
                          title: 'Mon emploi du temps',
                          action: 'Tout voir',
                          onAction: () => _openSchedule(slots),
                        ),

                        if (upcoming.isEmpty)
                          const _EmptyCard(
                            icon: Icons.calendar_month_rounded,
                            message:
                                'Aucun cours programmé pour le moment.',
                          )
                        else
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 14,
                            ),
                            padding:
                                const EdgeInsets.symmetric(vertical: 5),
                            decoration: _cardDecoration(),
                            child: Column(
                              children: upcoming.take(4).map((slot) {
                                return _UpcomingCourse(
                                  item: slot,
                                  onTap: () => _openSchedule(slots),
                                );
                              }).toList(),
                            ),
                          ),

                        const SizedBox(height: 24),

                        _SectionHeading(
                          title: 'Mes notes validées',
                          action: 'Tout voir',
                          onAction: () => _showGrades(grades),
                        ),

                        if (grades.isEmpty)
                          const _EmptyCard(
                            icon: Icons.grade_rounded,
                            message: 'Aucune note validée pour le moment.',
                          )
                        else
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: _cardDecoration(),
                            child: Column(
                              children: grades.take(4).map((grade) {
                                return ListTile(
                                  leading: const Icon(
                                    Icons.grade_rounded,
                                    color: _orange,
                                  ),
                                  title: Text(
                                    dashboardText(
                                      grade,
                                      ['evaluation'],
                                      fallback: 'Évaluation',
                                    ),
                                  ),
                                  subtitle: Text(
                                    dashboardText(
                                      grade,
                                      ['cours'],
                                      fallback: 'Cours',
                                    ),
                                  ),
                                  trailing: Text(
                                    '${dashboardText(grade, ['cote'])}/${dashboardText(grade, ['bareme'])}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),

                        _SectionHeading(
                          title: 'Mon suivi scolaire',
                          action: 'Détails',
                          onAction: () => _showPresences(presences),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            14, 2, 14, 20,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _SummaryCard(
                                  icon: Icons.event_available_rounded,
                                  title: 'Présences',
                                  value: '${presences.length}',
                                  subtitle: 'Enregistrements',
                                  color: _green,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _SummaryCard(
                                  icon: Icons.menu_book_rounded,
                                  title: 'Cours',
                                  value: '${slots.length}',
                                  subtitle: 'Créneaux au total',
                                  color: _blue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Footer fixe : toujours visible en bas.
            _StudentBottomNav(
              selectedIndex: _selectedIndex,
              onTap: (index) {
                final userFuture = _future;
                userFuture.then((data) {
                  if (!mounted) return;
                  _onNavigation(index, data.user);
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openSchedule(List<Map<String, dynamic>> slots) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FullSchedulePage(slots: slots),
      ),
    );
  }

  void _showPresences(
    List<Map<String, dynamic>> presences,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _PresencesPage(items: presences),
      ),
    );
  }

  void _showGrades(List<Map<String, dynamic>> grades) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _GradesPage(items: grades),
      ),
    );
  }
}

class _StudentData {
  const _StudentData(this.user, this.profile);

  final AppUser? user;
  final Map<String, dynamic> profile;
}

// --------------------------------------------------
// EN-TÊTE
// --------------------------------------------------

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({
    required this.user,
    required this.onNotification,
    required this.onProfile,
  });

  final AppUser? user;
  final VoidCallback onNotification;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final firstName = user?.firstname.trim() ?? '';
    final lastName = user?.lastname.trim() ?? '';
    final fullName = '$firstName $lastName'.trim();

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 25),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _primaryDark,
            _primary,
            Color(0xFF6968BC),
          ],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(25),
          bottomRight: Radius.circular(25),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Manager School',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Espace élève',
                      style: TextStyle(
                        color: Color(0xFFDCDCF4),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onNotification,
                tooltip: 'Notifications',
                icon: const Icon(
                  Icons.notifications_none_rounded,
                  color: Colors.white,
                  size: 26,
                ),
              ),
              InkWell(
                onTap: onProfile,
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.6),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: _primary,
                    size: 25,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName.isEmpty ? 'Bonjour 👋' : 'Bonjour, $firstName 👋',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'Heureux de vous retrouver !',
                  style: TextStyle(
                    color: Color(0xFFE2E2F7),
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
}

// --------------------------------------------------
// FOOTER FIXE
// --------------------------------------------------

class _StudentBottomNav extends StatelessWidget {
  const _StudentBottomNav({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 15,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.home_rounded,
                label: 'Accueil',
                selected: selectedIndex == 0,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.notifications_none_rounded,
                label: 'Notifications',
                selected: selectedIndex == 1,
                onTap: () => onTap(1),
              ),
              _NavItem(
                icon: Icons.person_outline_rounded,
                label: 'Profil',
                selected: selectedIndex == 2,
                onTap: () => onTap(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 17,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFECECFB)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: selected ? _primary : _muted,
                  size: 23,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  color: selected ? _primary : _muted,
                  fontSize: 10,
                  fontWeight:
                      selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// RACCOURCIS DU DASHBOARD
// --------------------------------------------------

class _Feature {
  const _Feature({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
}

const _features = [
  _Feature(
    title: 'Profil',
    subtitle: 'Mes informations',
    icon: Icons.person_rounded,
    color: _primary,
  ),
  _Feature(
    title: 'Notes',
    subtitle: 'Mes résultats',
    icon: Icons.bar_chart_rounded,
    color: _orange,
  ),
  _Feature(
    title: 'Frais scolaires',
    subtitle: 'Paiements et frais',
    icon: Icons.payments_rounded,
    color: _green,
  ),
  _Feature(
    title: 'Annonces',
    subtitle: 'Actualités',
    icon: Icons.campaign_rounded,
    color: _primary,
  ),
  _Feature(
    title: 'Emploi du temps',
    subtitle: 'Mes cours',
    icon: Icons.calendar_month_rounded,
    color: _blue,
  ),
  _Feature(
    title: 'Présences',
    subtitle: 'Mon historique',
    icon: Icons.fact_check_rounded,
    color: _green,
  ),
];

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.feature,
    required this.onTap,
  });

  final _Feature feature;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = Color.lerp(feature.color, Colors.white, 0.91)!;

    return Material(
      color: tint,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: feature.color,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  feature.icon,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const Spacer(),
              Text(
                feature.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _text,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                feature.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 9,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --------------------------------------------------
// TITRES DE SECTIONS
// --------------------------------------------------

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 11),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: _text,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Text(
                action,
                style: const TextStyle(
                  color: _primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// COURS
// --------------------------------------------------

class _UpcomingCourse extends StatelessWidget {
  const _UpcomingCourse({
    required this.item,
    required this.onTap,
  });

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final course = dashboardText(
      item,
      ['cours', 'matiere', 'matière'],
      fallback: 'Cours',
    );

    final day = dashboardText(item, ['jour'], fallback: '—');
    final start = dashboardText(
      item,
      ['heureDebut', 'heure_debut', 'debut'],
      fallback: '--:--',
    );
    final end = dashboardText(
      item,
      ['heureFin', 'heure_fin', 'fin'],
      fallback: '--:--',
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 49,
              decoration: BoxDecoration(
                color: const Color(0xFFF0F0FB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    day.length >= 3 ? day.substring(0, 3) : day,
                    style: const TextStyle(
                      color: _primary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(
                    Icons.calendar_today_rounded,
                    color: _primary,
                    size: 14,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _text,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$start – $end',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Professeur : ${_professorName(item)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _muted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              color: _text,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              color: _text,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.message,
  });

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 2, 14, 0),
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Icon(icon, size: 31, color: _muted),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// PAGE EMPLOI DU TEMPS
// --------------------------------------------------

class _FullSchedulePage extends StatelessWidget {
  const _FullSchedulePage({required this.slots});

  final List<Map<String, dynamic>> slots;

  @override
  Widget build(BuildContext context) {
    final sorted = List<Map<String, dynamic>>.from(slots)
      ..sort((a, b) {
        final dayA = _dayIndex(dashboardText(a, ['jour']));
        final dayB = _dayIndex(dashboardText(b, ['jour']));

        if (dayA != dayB) return dayA.compareTo(dayB);

        return dashboardText(
          a,
          ['heureDebut', 'heure_debut', 'debut'],
          fallback: '23:59',
        ).compareTo(
          dashboardText(
            b,
            ['heureDebut', 'heure_debut', 'debut'],
            fallback: '23:59',
          ),
        );
      });

    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final slot in sorted) {
      final day = dashboardText(
        slot,
        ['jour'],
        fallback: 'Jour non renseigné',
      );
      grouped.putIfAbsent(day, () => []).add(slot);
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Mon emploi du temps'),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
      ),
      body: sorted.isEmpty
          ? const Center(
              child: _EmptyCard(
                icon: Icons.calendar_month_rounded,
                message: 'Aucun créneau disponible.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text(
                  '${sorted.length} créneau(x) programmé(s)',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 10),
                ...grouped.entries.map((entry) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            color: _primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: _cardDecoration(),
                        child: Column(
                          children: entry.value.map((slot) {
                            return _UpcomingCourse(
                              item: slot,
                              onTap: () {},
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
    );
  }
}

// --------------------------------------------------
// PAGE PRÉSENCES
// --------------------------------------------------

class _GradesPage extends StatelessWidget {
  const _GradesPage({required this.items});

  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: _background,
        appBar: AppBar(
          title: const Text('Mes notes'),
          backgroundColor: _primary,
          foregroundColor: Colors.white,
        ),
        body: items.isEmpty
            ? const Center(
                child: _EmptyCard(
                  icon: Icons.grade_rounded,
                  message: 'Aucune note validée disponible.',
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(14),
                children: items.map((item) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 9),
                    decoration: _cardDecoration(),
                    child: ListTile(
                      leading: const Icon(
                        Icons.grade_rounded,
                        color: _orange,
                      ),
                      title: Text(
                        dashboardText(
                          item,
                          ['evaluation'],
                          fallback: 'Évaluation',
                        ),
                        style: const TextStyle(
                          color: _text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        dashboardText(item, ['cours'], fallback: 'Cours'),
                      ),
                      trailing: Text(
                        '${dashboardText(item, ['cote'])}/${dashboardText(item, ['bareme'])}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  );
                }).toList(),
              ),
      );
}

class _PresencesPage extends StatelessWidget {
  const _PresencesPage({required this.items});

  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        title: const Text('Mes présences'),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
      ),
      body: items.isEmpty
          ? const Center(
              child: _EmptyCard(
                icon: Icons.event_available_rounded,
                message: 'Aucune présence enregistrée.',
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                final status = dashboardText(
                  item,
                  ['statut', 'status'],
                  fallback: '—',
                );

                final normalized = status.toLowerCase();
                final color = switch (normalized) {
                  'present' || 'présent' => _green,
                  'absent' => const Color(0xFFBF5555),
                  _ => _orange,
                };

                return Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  decoration: _cardDecoration(),
                  child: ListTile(
                    leading: Icon(
                      Icons.event_available_rounded,
                      color: color,
                    ),
                    title: Text(
                      dashboardText(item, ['date', 'jour']),
                      style: const TextStyle(
                        color: _text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    subtitle: Text(
                      dashboardText(
                        item,
                        ['observation', 'commentaire'],
                        fallback: 'Aucune observation',
                      ),
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Text(
                      status,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

// --------------------------------------------------
// UTILITAIRES
// --------------------------------------------------

String _professorName(Map<String, dynamic> item) {
  final professor = item['professeur'];

  if (professor is Map) {
    final first = professor['prenom']?.toString().trim() ?? '';
    final last = professor['nom']?.toString().trim() ?? '';
    final fullName = '$first $last'.trim();

    if (fullName.isNotEmpty) return fullName;
  }

  return 'Non renseigné';
}

int _dayIndex(String day) {
  const days = [
    'lundi',
    'mardi',
    'mercredi',
    'jeudi',
    'vendredi',
    'samedi',
    'dimanche',
  ];

  final index = days.indexOf(day.trim().toLowerCase());
  return index >= 0 ? index : 99;
}

BoxDecoration _cardDecoration() {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.025),
        blurRadius: 12,
        offset: const Offset(0, 3),
      ),
    ],
  );
}
