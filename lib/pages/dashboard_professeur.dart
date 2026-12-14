import 'dart:async';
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
  int _unreadMessages = 0;
  Timer? _messagesTimer;

  @override
  void initState() {
    super.initState();
    _future = _load();
    _refreshUnreadMessages();
    _messagesTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshUnreadMessages(),
    );
  }

  @override
  void dispose() {
    _messagesTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshUnreadMessages() async {
    try {
      final responses = await Future.wait([
        _api.teacherMessages(),
        _api.schoolUnreadMessages(),
      ]);

      if (!mounted) return;

      setState(() {
        _unreadMessages =
            (int.tryParse(responses[0]['nonLus']?.toString() ?? '') ?? 0) +
            (int.tryParse(responses[1]['nonLus']?.toString() ?? '') ?? 0);
      });
    } catch (e) {
      debugPrint('Erreur chargement messages non lus : $e');
    }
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
          // ACCUEIL
          _currentPage = null;
          break;

        case 1:
          // MESSAGES
          _currentPage = MessagesProfesseurPage(
            onUnreadCountChanged: (_) => _refreshUnreadMessages(),
          );
          break;

        case 2:
          // HORAIRE
          _currentPage = EmploiDuTempsPage(
            schedule: schedule,
          );
          break;

        case 3:
          // PROFIL
          _currentPage = ProfilProfesseurPage(
            teacher: teacher,
          );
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
                        padding: const EdgeInsets.only(bottom: 24),
                        children: [
                          // EN-TÊTE D'ACCUEIL
                          Container(
                            margin: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: const Color(0xff25324B),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Bonjour et bienvenue',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(
                                  '${data.user?.firstname ?? ''} ${data.user?.lastname ?? ''}'
                                          .trim()
                                          .isEmpty
                                      ? data.user?.username ?? 'Professeur'
                                      : '${data.user?.firstname ?? ''} ${data.user?.lastname ?? ''}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  subtitle,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // TITRE DES ACTIVITÉS
                          const Padding(
                            padding: EdgeInsets.fromLTRB(20, 22, 20, 14),
                            child: Text(
                              'Mes activités',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Color(0xff25324B),
                              ),
                            ),
                          ),

                          // MODULES
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: 1.60,
                              children: [
                                _DashboardTile(
                                  title: 'Mon horaire',
                                  icon: Icons.calendar_month_rounded,
                                  color: const Color(0xff356AE6),
                                  onTap: () => _showSchedule(schedule),
                                ),
                                _DashboardTile(
                                  title: 'Mes classes',
                                  icon: Icons.groups_rounded,
                                  color: const Color(0xff607D8B),
                                  onTap: () => _open(
                                    MesClassesPage(
                                      schedule: schedule,
                                      schoolName: schoolName,
                                    ),
                                  ),
                                ),
                                _DashboardTile(
                                  title: 'Gestion des notes',
                                  icon: Icons.edit_note_rounded,
                                  color: const Color(0xffE58A25),
                                  onTap: () => _open(
                                    const TeacherGradesPage(),
                                  ),
                                ),
                                _DashboardTile(
                                  title: 'Préparations',
                                  icon: Icons.menu_book_rounded,
                                  color: const Color(0xff168CDB),
                                  onTap: () => _open(
                                    const TeacherPreparationsPage(),
                                  ),
                                ),
                                _DashboardTile(
                                  title: 'Annonces',
                                  icon: Icons.campaign_rounded,
                                  color: const Color(0xffD69B18),
                                  onTap: () => _showModule(
                                    'Annonces',
                                    'Les communications de la direction apparaîtront dans cet espace.',
                                    Icons.campaign_rounded,
                                  ),
                                ),
                                _DashboardTile(
                                  title: 'Assistance',
                                  icon: Icons.support_agent_rounded,
                                  color: const Color(0xff159B78),
                                  onTap: () => _showModule(
                                    'Assistance',
                                    'Retrouvez ici les coordonnées et les informations de contact de votre établissement.',
                                    Icons.support_agent_rounded,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          // MESSAGE PÉDAGOGIQUE
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 14),
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: const Color(0xffEAF0F8),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.lightbulb_outline_rounded,
                                  color: Color(0xff25324B),
                                  size: 25,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Enseigner, accompagner et faire réussir chaque élève.',
                                    style: TextStyle(
                                      color: Color(0xff344054),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
              ),
              _TeacherBottomNavigation(
                selectedIndex: _selectedBottomIndex,
                unreadCount: _unreadMessages,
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
            vertical: 7,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 23,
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
    required this.unreadCount,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;
  final int unreadCount;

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
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(
                              item.icon,
                              size: 21,
                              color: selected
                                  ? _teacherPrimary
                                  : const Color(0xff98A2B3),
                            ),
                            if (index == 1 && unreadCount > 0)
                              Positioned(
                                right: -11,
                                top: -8,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 17,
                                    minHeight: 17,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xffE53935),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Text(
                                    unreadCount > 99 ? '99+' : '$unreadCount',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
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
