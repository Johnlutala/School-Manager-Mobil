import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import '../models/user.dart';
import '../service/session_service.dart';
import 'Admin/admin_autorisations.dart';
import 'Admin/admin_ecoles.dart';
import 'Admin/admin_finances.dart';
import 'Admin/admin_personnel.dart';
import 'Admin/profil_admin.dart';
import 'Admin/admin_style.dart';
import 'admin_workflows.dart';
import 'dashboard_shell.dart';
import 'messaging_inbox.dart';

class DashboardAdmin extends StatefulWidget {
  const DashboardAdmin({super.key, this.api});

  final MobileApi? api;

  @override
  State<DashboardAdmin> createState() => _DashboardAdminState();
}

class _DashboardAdminState extends State<DashboardAdmin> {
  late final MobileApi _api;
  late Future<_AdminData> _future;
  int _selectedTab = 0;
  bool _visitedFinance = false;
  bool _visitedProfile = false;

  final ScrollController _scrollController = ScrollController();
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _tabRevision = ValueNotifier<int>(0);
  final _navigatorObserver = _AdminNavigatorObserver();

static const Color primary = Color(0xff193B64);
static const Color background = Color(0xffEEF2F7);
static const Color textDark = Color(0xff1E293B);
static const Color textGrey = Color(0xff64748B);
static const Color border = Color(0xffE2E8F0);

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? MobileApi();
    _future = _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _tabRevision.dispose();
    _navigatorObserver.dispose();
    super.dispose();
  }

  Future<_AdminData> _load() async {
    final user = await const SessionService().currentUser();
    final dashboard = await _api.adminDashboard();
    return _AdminData(user, dashboard);
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() {
      _future = request;
    });
    _tabRevision.value++;
    await request;
  }

  void _open(Widget page) {
    _navigatorKey.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  void _goHome() {
    if (_selectedTab != 0) {
      setState(() => _selectedTab = 0);
      return;
    }
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _selectTab(int index) {
    _navigatorKey.currentState?.popUntil((route) => route.isFirst);
    if (index == 0) {
      _goHome();
      _tabRevision.value++;
      return;
    }
    setState(() {
      _selectedTab = index;
      if (index == 1) _visitedFinance = true;
      if (index == 2) _visitedProfile = true;
    });
    _tabRevision.value++;
  }

  void _showMenu(AppUser? user) {
  final fullName = '${user?.firstname ?? ''} ${user?.lastname ?? ''}'.trim();

  final name =
      fullName.isNotEmpty ? fullName : user?.username ?? 'Administrateur';

  showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Menu administration',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (dialogContext, animation, secondaryAnimation) {
      final screenWidth = MediaQuery.of(dialogContext).size.width;

      return Align(
        alignment: Alignment.centerLeft,
        child: Material(
          color: Colors.white,
          child: SizedBox(
            width: (screenWidth * 0.60).clamp(0.0, 300.0),
            height: double.infinity,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                    color: primary,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 27,
                          backgroundColor: Colors.white24,
                          child: Icon(
                            Icons.admin_panel_settings_outlined,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'Administrateur',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'MANAGER SCHOOL',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 10,
                            letterSpacing: 1.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      children: [
                        _MenuItem(
                          icon: Icons.home_outlined,
                          title: 'Tableau de bord',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _goHome();
                          },
                        ),
                        _MenuItem(
                          icon: Icons.school_outlined,
                          title: 'Gestion des écoles',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(AdminEcolesPage(api: _api));
                          },
                        ),
                        _MenuItem(
                          icon: Icons.account_balance_wallet_outlined,
                          title: 'Finances',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _selectTab(1);
                          },
                        ),
                        _MenuItem(
                          icon: Icons.people_outline,
                          title: 'Personnel',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(const AdminPersonnelPage());
                          },
                        ),
                        _MenuItem(
                          icon: Icons.verified_outlined,
                          title: 'Autorisations',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(const AdminAutorisationsPage());
                          },
                        ),
                        _MenuItem(
                          icon: Icons.chat_bubble_outline_rounded,
                          title: 'Messages',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(MessagingInboxPage(api: _api, isAdmin: true));
                          },
                        ),
                        const Divider(
                          indent: 18,
                          endIndent: 18,
                          height: 24,
                        ),
                        _MenuItem(
                          icon: Icons.fact_check_outlined,
                          title: 'Cotations',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(const AdminNotesPage());
                          },
                        ),
                        _MenuItem(
                          icon: Icons.menu_book_outlined,
                          title: 'Préparations',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(const AdminPreparationsPage());
                          },
                        ),
                        _MenuItem(
                          icon: Icons.manage_accounts_outlined,
                          title: 'Utilisateurs',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(const AdminUsersPage());
                          },
                        ),
                        _MenuItem(
                          icon: Icons.assessment_outlined,
                          title: 'Bulletins annuels',
                          onTap: () {
                            Navigator.pop(dialogContext);
                            _open(const AdminAnnualReportsPage());
                          },
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Manager School • Administration',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
        ),
        child: child,
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _navigatorObserver.hasSubpage,
      builder: (context, hasSubpage, _) => PopScope(
        canPop: _selectedTab == 0 && !hasSubpage,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          final navigator = _navigatorKey.currentState;
          if (navigator != null && navigator.canPop()) {
            navigator.maybePop();
          } else {
            _selectTab(0);
          }
        },
        child: DashboardShell(
          title: ['Administration', 'Mouvements financiers', 'Mon profil']
              [_selectedTab],
          color: primary,
          showAppBar: !hasSubpage,
          bottomNavigationBar: _BottomNavigation(
            selectedIndex: _selectedTab,
            onSelected: _selectTab,
          ),
          child: Navigator(
            key: _navigatorKey,
            observers: [_navigatorObserver],
            onGenerateRoute: (settings) => MaterialPageRoute<void>(
              settings: settings,
              builder: (_) => ValueListenableBuilder<int>(
                valueListenable: _tabRevision,
                builder: (context, revision, child) => _buildTabs(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return IndexedStack(
          index: _selectedTab,
          children: [
            Container(
              color: background,
              child: FutureBuilder<_AdminData>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(
                      child: CircularProgressIndicator(color: primary),
                    );
                  }

                  if (snapshot.hasError) {
                    return DashboardError(
                      message: snapshot.error.toString(),
                      retry: () {
                        setState(() {
                          _future = _load();
                        });
                        _tabRevision.value++;
                      },
                    );
                  }

                  final result = snapshot.data!;

                  return RefreshIndicator(
                    color: primary,
                    onRefresh: _refresh,
                    child: ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                      children: [
                        _buildTopBar(result.user),
                        const SizedBox(height: 24),
                        _buildGreeting(result.user),
                        const SizedBox(height: 26),
                        _buildQuickActions(),
                      ],
                    ),
                  );
                },
              ),
            ),
            if (_visitedFinance)
              const AdminFinancesPage(embedded: true)
            else
              const SizedBox.shrink(),
            if (_visitedProfile)
              const ProfilAdminPage()
            else
              const SizedBox.shrink(),
          ],
    );
  }

  Widget _buildTopBar(AppUser? user) {
    return Row(
      children: [
        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            borderRadius: BorderRadius.circular(13),
            onTap: () => _showMenu(user),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: border),
              ),
              child: const Icon(
                Icons.menu_rounded,
                color: primary,
                size: 25,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MANAGER SCHOOL',
                style: TextStyle(
                  color: primary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Espace administration',
                style: TextStyle(
                  color: textGrey,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGreeting(AppUser? user) {
    final fullName = '${user?.firstname ?? ''} ${user?.lastname ?? ''}'.trim();

    final name =
        fullName.isNotEmpty ? fullName : user?.username ?? 'Administrateur';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Tableau de bord',
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: textDark,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Bienvenue dans votre espace, $name.',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12,
            color: textGrey,
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      _ActionData(
        title: 'Écoles',
        subtitle: 'Établissements',
        icon: Icons.school_outlined,
        onTap: () => _open(AdminEcolesPage(api: _api)),
      ),
      _ActionData(
        title: 'Finances',
        subtitle: 'Entrées et sorties',
        icon: Icons.account_balance_wallet_outlined,
        onTap: () => _selectTab(1),
      ),
      _ActionData(
        title: 'Personnel',
        subtitle: 'Gestion des agents',
        icon: Icons.groups_outlined,
        onTap: () => _open(const AdminPersonnelPage()),
      ),
      _ActionData(
        title: 'Autorisations',
        subtitle: 'Demandes à valider',
        icon: Icons.verified_outlined,
        onTap: () => _open(const AdminAutorisationsPage()),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent:
            100 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.8),
      ),
      itemBuilder: (context, index) {
        return _ActionCard(action: actions[index]);
      },
    );
  }

  Widget _buildFinance(Map<String, dynamic> data) {
    final rawFinance = data['finance'];

    final Map<String, dynamic> finance =
        rawFinance is Map ? Map<String, dynamic>.from(rawFinance) : {};

    if (finance.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: _cardDecoration(),
        child: const Text(
          'Aucune donnée financière disponible.',
          style: TextStyle(color: textGrey, fontSize: 13),
        ),
      );
    }

    return Column(
      children: finance.entries.map((entry) {
        final rawValues = entry.value;

        final Map<String, dynamic> values =
            rawValues is Map ? Map<String, dynamic>.from(rawValues) : {};

        final entrees = _number(values['entrees']);
        final sorties = _number(values['sorties']);
        final solde = _number(values['solde']);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xffEEF2F8),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.account_balance_outlined,
                      color: primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entry.key,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  _FinanceValue(
                    label: 'Entrées',
                    value: _formatNumber(entrees),
                    color: textDark,
                  ),
                  _FinanceValue(
                    label: 'Sorties',
                    value: _formatNumber(sorties),
                    color: textDark,
                  ),
                  _FinanceValue(
                    label: 'Solde',
                    value: _formatNumber(solde),
                    color: solde >= 0 ? primary : const Color(0xffD65B5B),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  static double _number(dynamic value) {
    if (value is num) return value.toDouble();

    return double.tryParse(
          value?.toString().replaceAll(',', '.') ?? '',
        ) ??
        0;
  }

  static String _formatNumber(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2);
  }

  static BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: border),
    );
  }
}

// TITRE DE SECTION
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AdminStyle.text,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12, color: AdminStyle.muted),
              ),
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 4),
          trailing!,
        ],
      ],
    );
  }
}

// =====================================================
// MENU
// =====================================================

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      dense: true,
      leading: Icon(icon, color: _DashboardAdminState.primary, size: 22),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: _DashboardAdminState.textDark,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: _DashboardAdminState.textGrey,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}

// STATISTIQUES
class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: _DashboardAdminState.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 14),
              Text(
                value,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 25,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                style: const TextStyle(
                  color: _DashboardAdminState.textGrey,
                  fontSize: 12,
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

// ACCÈS RAPIDES
class _ActionData {
  const _ActionData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({required this.action});

  final _ActionData action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: action.onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: const Color(0xffE9EDF2)),
          ),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: const Color(0xffF0F3F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  action.icon,
                  color: _DashboardAdminState.primary,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _DashboardAdminState.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      action.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: _DashboardAdminState.textGrey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================
// FINANCES
// =====================================================

class _FinanceValue extends StatelessWidget {
  const _FinanceValue({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: _DashboardAdminState.textGrey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// NAVIGATION INFÉRIEURE
// =====================================================

class _BottomNavigation extends StatelessWidget {
  const _BottomNavigation({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        height: 66,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(
            top: BorderSide(color: Color(0xffE9EDF2)),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              icon: Icons.home_rounded,
              label: 'Accueil',
              selected: selectedIndex == 0,
              onTap: () => onSelected(0),
            ),
            _NavItem(
              icon: Icons.account_balance_wallet_outlined,
              label: 'Finances',
              selected: selectedIndex == 1,
              onTap: () => onSelected(1),
            ),
            _NavItem(
              icon: Icons.person_outline_rounded,
              label: 'Profil',
              selected: selectedIndex == 2,
              onTap: () => onSelected(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color =
        selected ? _DashboardAdminState.primary : const Color(0xff98A2B3);

    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: Tooltip(
          message: label,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 21),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =====================================================
// DONNÉES
// =====================================================

class _AdminNavigatorObserver extends NavigatorObserver {
  final hasSubpage = ValueNotifier<bool>(false);
  final _pages = <Route<dynamic>>{};

  void _update() => hasSubpage.value = _pages.length > 1;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) _pages.add(route);
    _update();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _pages.remove(route);
    _update();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _pages.remove(route);
    _update();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _pages.remove(oldRoute);
    if (newRoute is PageRoute) _pages.add(newRoute);
    _update();
  }

  void dispose() => hasSubpage.dispose();
}

class _AdminData {
  const _AdminData(this.user, this.dashboard);

  final AppUser? user;
  final Map<String, dynamic> dashboard;
}
