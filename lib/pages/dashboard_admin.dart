import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import '../models/user.dart';
import '../service/session_service.dart';
import 'admin_workflows.dart';
import 'dashboard_shell.dart';

class DashboardAdmin extends StatefulWidget {
  const DashboardAdmin({super.key});

  @override
  State<DashboardAdmin> createState() => _DashboardAdminState();
}

class _DashboardAdminState extends State<DashboardAdmin> {
  final _api = MobileApi();
  late Future<_AdminData> _future;

  static const Color primaryGreen = Color(0xff078C69);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_AdminData> _load() async {
    final user = await const SessionService().currentUser();
    final dashboard = await _api.adminDashboard();
    return _AdminData(user, dashboard);
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      title: 'Dashboard',
      color: primaryGreen,
      child: FutureBuilder<_AdminData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: primaryGreen),
            );
          }

          if (snapshot.hasError) {
            return DashboardError(
              message: snapshot.error.toString(),
              retry: () => setState(() => _future = _load()),
            );
          }

          final result = snapshot.data!;
          final data = result.dashboard;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _AdminHeader(
                  user: result.user,
                  data: data,
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 22, 16, 12),
                  child: Text(
                    'Accès rapide',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xff25324B),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.35,
                    children: [
                      _Shortcut(
                        title: 'Cotations à valider',
                        icon: Icons.fact_check_rounded,
                        color: const Color(0xff16A9D6),
                        onTap: () =>
                            _openWorkflow(context, const AdminNotesPage()),
                      ),
                      _Shortcut(
                        title: 'Préparations',
                        icon: Icons.menu_book_rounded,
                        color: const Color(0xff9367DC),
                        onTap: () => _openWorkflow(
                          context,
                          const AdminPreparationsPage(),
                        ),
                      ),
                      _Shortcut(
                        title: 'Utilisateurs',
                        icon: Icons.people_alt_rounded,
                        color: const Color(0xff3498DB),
                        onTap: () =>
                            _openWorkflow(context, const AdminUsersPage()),
                      ),
                      _Shortcut(
                        title: 'Bulletins annuels',
                        icon: Icons.assessment_rounded,
                        color: const Color(0xff20B5C3),
                        onTap: () => _openWorkflow(
                          context,
                          const AdminAnnualReportsPage(),
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
                  child: Text(
                    'Statistiques de l’établissement',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xff25324B),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.55,
                    children: [
                      _MetricCard(
                        title: 'Élèves actifs',
                        value: dashboardText(
                          data,
                          ['elevesActifs'],
                          fallback: '0',
                        ),
                        icon: Icons.groups_rounded,
                        color: const Color(0xff356AE6),
                      ),
                      _MetricCard(
                        title: 'Professeurs',
                        value: dashboardText(
                          data,
                          ['professeursActifs'],
                          fallback: '0',
                        ),
                        icon: Icons.co_present_rounded,
                        color: const Color(0xffE16D3A),
                      ),
                      _MetricCard(
                        title: 'Classes',
                        value: dashboardText(
                          data,
                          ['classesActives'],
                          fallback: '0',
                        ),
                        icon: Icons.account_tree_rounded,
                        color: const Color(0xff6C63D9),
                      ),
                      _MetricCard(
                        title: 'Présences validées',
                        value: dashboardText(
                          data,
                          ['presencesValideesAujourdhui'],
                          fallback: '0',
                        ),
                        icon: Icons.fact_check_rounded,
                        color: const Color(0xff159A6B),
                      ),
                    ],
                  ),
                ),
                Card(
                  margin: const EdgeInsets.fromLTRB(14, 18, 14, 24),
                  elevation: 1,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.fact_check_rounded,
                              color: primaryGreen,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Contrôle journalier',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${dashboardText(data, [
                                'presencesElevesAujourdhui',
                                'presencesValideesAujourdhui',
                              ], fallback: '0')} présences enregistrées aujourd’hui.',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xff667085),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openWorkflow(BuildContext context, Widget page) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => page),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  const _AdminHeader({
    required this.user,
    required this.data,
  });

  final AppUser? user;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final fullName = '${user?.firstname ?? ''} ${user?.lastname ?? ''}'.trim();
    final name =
        fullName.isEmpty ? user?.username ?? 'Administrateur' : fullName;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xff05664F),
            Color(0xff078C69),
            Color(0xff10A579),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(22),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.school_rounded, color: Colors.white, size: 25),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'MANAGER SCHOOL',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    fontSize: 15,
                  ),
                ),
              ),
              Icon(
                Icons.notifications_none_rounded,
                color: Colors.white,
                size: 25,
              ),
            ],
          ),
          const SizedBox(height: 26),
          Row(
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white70,
                    width: 3,
                  ),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_rounded,
                  color: Color(0xff078C69),
                  size: 38,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bienvenue,',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Espace administration',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              _HeaderInfo(
                icon: Icons.groups_rounded,
                label: 'Élèves',
                value: dashboardText(
                  data,
                  ['elevesActifs'],
                  fallback: '0',
                ),
              ),
              const SizedBox(width: 12),
              _HeaderInfo(
                icon: Icons.co_present_rounded,
                label: 'Professeurs',
                value: dashboardText(
                  data,
                  ['professeursActifs'],
                  fallback: '0',
                ),
              ),
              const SizedBox(width: 12),
              _HeaderInfo(
                icon: Icons.account_tree_rounded,
                label: 'Classes',
                value: dashboardText(
                  data,
                  ['classesActives'],
                  fallback: '0',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderInfo extends StatelessWidget {
  const _HeaderInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.13),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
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
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(
              color: const Color(0xffE8EAED),
              width: 0.7,
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: 5,
            vertical: 12,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 27),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xff555B65),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xffEAECF0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 23),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    color: color,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xff667085),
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

class _AdminData {
  const _AdminData(this.user, this.dashboard);

  final AppUser? user;
  final Map<String, dynamic> dashboard;
}
