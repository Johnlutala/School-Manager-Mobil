import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import '../models/user.dart';
import '../service/session_service.dart';
import 'Professeur/mes_classes_page.dart';
import 'dashboard_shell.dart';
import 'Professeur/teacher_workflows.dart';
import 'Professeur/horaire_prof.dart';
import 'Professeur/profil_professeur.dart';
import 'Professeur/message_professeur.dart';

const _teacherPrimary = Color(0xff0757C8);

class DashboardProfesseur extends StatefulWidget {
  const DashboardProfesseur({super.key});

  @override
  State<DashboardProfesseur> createState() => _DashboardProfesseurState();
}

class _DashboardProfesseurState extends State<DashboardProfesseur> {
  final _api = MobileApi();

  late Future<_TeacherData> _future;
  int _selectedBottomIndex = 0;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_TeacherData> _load() async {
    final results = await Future.wait<dynamic>([
      const SessionService().currentUser(),
      _api.teacherDashboard(),
      _api.teacherGrades(),
      _api.teacherPreparations(),
    ]);

    return _TeacherData(
      results[0] as AppUser?,
      results[1] as Map<String, dynamic>,
      results[2] as Map<String, dynamic>,
      results[3] as Map<String, dynamic>,
    );
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() => _future = request);
    await request;
  }

  Widget? _currentPage;
  void _open(Widget page) {
    setState(() {
      _currentPage = page;
      _selectedBottomIndex = -1;
    });
  }

  void _showModule(
    String title,
    String message,
    IconData icon,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Column(
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: _teacherPrimary.withValues(alpha: .10),
              child: Icon(
                icon,
                color: _teacherPrimary,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Color(0xff667085),
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showSchedule(
    List<Map<String, dynamic>> schedule,
  ) {
    _open(
      EmploiDuTempsPage(
        schedule: schedule,
      ),
    );
  }

  void _onBottomNavigation(
    int index,
    List<Map<String, dynamic>> schedule,
    Map<String, dynamic> teacher,
  ) {
    setState(() {
      _selectedBottomIndex = index;

      switch (index) {
        case 0:
          // Profil
          _currentPage = ProfilProfesseurPage(
            teacher: teacher,
          );
          break;

        case 1:
          // Messages
          _currentPage = const MessagesProfesseurPage();
          break;

        case 2:
          // Horaire
          _currentPage = EmploiDuTempsPage(
            schedule: schedule,
          );
          break;

        case 3:
          // Accueil
          _currentPage = null;
          break;
      }
    });
    
  }

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      title: 'Espace professeur',
      color: _teacherPrimary,
      child: FutureBuilder<_TeacherData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: _teacherPrimary,
              ),
            );
          }

          if (snapshot.hasError) {
            return DashboardError(
              message: snapshot.error.toString(),
              retry: () {
                setState(() {
                  _future = _load();
                });
              },
            );
          }

          final data = snapshot.data!;

          final teacher = _record(
            data.dashboard,
            'professeur',
          );

          final school = _record(
            teacher,
            'ecole',
          );

          final schedule = dashboardRecords(
            data.dashboard,
            [
              'chargeHoraire',
              'charge_horaire',
              'creneaux',
              'cours',
            ],
          );

          final section = dashboardText(
            teacher,
            ['section'],
            fallback: '',
          );

          final schoolName = dashboardText(
            school,
            ['nom'],
            fallback: 'Établissement',
          );

          final subtitle =
              section.isEmpty ? schoolName : '$schoolName • $section';

          return Column(
            children: [
              Expanded(
                child: _currentPage ??
                    RefreshIndicator(
                      onRefresh: _refresh,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(
                          bottom: 20,
                        ),
                        children: [
                          DashboardHeader(
                            user: data.user,
                            title: 'Bienvenue',
                            subtitle: subtitle,
                            color: _teacherPrimary,
                            icon: Icons.co_present_rounded,
                          ),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(
                              20,
                              20,
                              20,
                              12,
                            ),
                            child: Text(
                              'Dashboard',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xff263248),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                            ),
                            child: GridView.count(
                              crossAxisCount: 3,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: .94,
                              children: [
                              
                                _DashboardTile(
                                  title: 'Charge horaire',
                                  icon: Icons.calendar_month_rounded,
                                  color: const Color(0xff1769E8),
                                  onTap: () => _showSchedule(schedule),
                                ),
                                _DashboardTile(
                                  title: 'Mes classes',
                                  icon: Icons.groups_rounded,
                                  color: const Color(0xff7256D9),
                                  onTap: () => _open(
                                    MesClassesPage(
                                      schedule: schedule,
                                      schoolName: schoolName,
                                    ),
                                  ),
                                ),
                                _DashboardTile(
                                  title: 'Cotations',
                                  icon: Icons.assignment_rounded,
                                  color: const Color(0xffF07824),
                                  onTap: () => _open(
                                    const TeacherGradesPage(),
                                  ),
                                ),
                                _DashboardTile(
                                  title: 'Préparations cours',
                                  icon: Icons.menu_book_rounded,
                                  color: const Color(0xff168CDB),
                                  onTap: () => _open(
                                    const TeacherPreparationsPage(),
                                  ),
                                ),

                                _DashboardTile(
                                  title: 'Annonces',
                                  icon: Icons.campaign_rounded,
                                  color: const Color(0xffF5A000),
                                  onTap: () => _showModule(
                                    'Annonces',
                                    'Les communications de la direction '
                                        'apparaîtront dans cet espace.',
                                    Icons.campaign_rounded,
                                  ),
                                ),

                                _DashboardTile(
                                  title: 'Contact',
                                  icon: Icons.call_rounded,
                                  color: const Color(0xff13A66B),
                                  onTap: () => _showModule(
                                    'Contact',
                                    'Les coordonnées de votre '
                                        'établissement pourront être '
                                        'affichées ici.',
                                    Icons.call_rounded,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],
                      ),
                    ),
              ),
              _TeacherBottomNavigation(
                selectedIndex: _selectedBottomIndex,
                onTap: (index) {
                  _onBottomNavigation(
                    index,
                    schedule,
                    teacher,
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

// DONNÉES DU DASHBOARD

class _TeacherData {
  const _TeacherData(
    this.user,
    this.dashboard,
    this.grades,
    this.preparations,
  );

  final AppUser? user;
  final Map<String, dynamic> dashboard;
  final Map<String, dynamic> grades;
  final Map<String, dynamic> preparations;
}

// CARTE D'UNE ICÔNE

class _DashboardTile extends StatelessWidget {
  const _DashboardTile({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: const Color(0xffE9EDF4),
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 11,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 27,
                color: color,
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xff344054),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// BARRE DE NAVIGATION INFÉRIEURE

class _TeacherBottomNavigation extends StatelessWidget {
  const _TeacherBottomNavigation({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  static const _items = [

     _BottomItem(
      'Accueil',
      Icons.home_rounded,
    ),
    _BottomItem(
      'Messages',
      Icons.chat_bubble_rounded,
    ),
    _BottomItem(
      'Horaire',
      Icons.calendar_month_rounded,
    ),
     _BottomItem(
      'Profil',
      Icons.person_rounded,
    ),
   
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Color(0xffE9EDF4),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(
            _items.length,
            (index) {
              final item = _items[index];
              final selected = selectedIndex == index;

              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 9,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          item.icon,
                          size: 21,
                          color: selected
                              ? _teacherPrimary
                              : const Color(0xff98A2B3),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w500,
                            color: selected
                                ? _teacherPrimary
                                : const Color(0xff667085),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BottomItem {
  const _BottomItem(
    this.label,
    this.icon,
  );

  final String label;
  final IconData icon;
}

// UTILITAIRE
Map<String, dynamic> _record(
  Map<String, dynamic> parent,
  String key,
) {
  final value = parent[key];

  return value is Map ? Map<String, dynamic>.from(value) : const {};
}
