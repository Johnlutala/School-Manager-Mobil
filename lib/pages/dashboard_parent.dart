import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import 'Parent/enfant.dart';
import 'Parent/message_parent.dart';
import 'Parent/profil_parent.dart';
import 'dashboard_shell.dart';
import 'dart:async';

const _parentColor = Color.fromARGB(255, 90, 102, 172);

class DashboardParent extends StatefulWidget {
  const DashboardParent({super.key});

  @override
  State<DashboardParent> createState() => _DashboardParentState();
}

class _DashboardParentState extends State<DashboardParent> {
  final _api = MobileApi();

  late Future<Map<String, dynamic>> _future;

  int _selectedBottomIndex = 0;
  Widget? _currentPage;

  int _unreadMessages = 0;
  Timer? _messagesTimer;

  @override
  void initState() {
    super.initState();

    _future = _load();

    _refreshUnreadMessages();

    // Actualisation automatique toutes les 15 secondes.
    _messagesTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshUnreadMessages(),
    );
  }

  @override
  void dispose() {
    _messagesTimer?.cancel();
    super.dispose();
  }

  Future<void> _refreshUnreadMessages() async {
    debugPrint('🔔 DEBUT VERIFICATION BADGE MESSAGES');
    try {
      final response = await _api.parentUnreadMessages();
      debugPrint('🔔 REPONSE MESSAGES NON LUS : $response');
      if (!mounted) return;

      final data = response['data'] ?? response;

      final count =
          data is Map ? int.tryParse(data['nonLus']?.toString() ?? '') ?? 0 : 0;

      if (count != _unreadMessages) {
        setState(() {
          _unreadMessages = count;
        });
      }
    } catch (e) {
      debugPrint('Erreur compteur messages non lus : $e');
    }
  }

  Future<Map<String, dynamic>> _load() {
    return _api.parentProfile();
  }

  Future<void> _refresh() async {
    final request = _load();

    setState(() {
      _future = request;
    });

    try {
      await request;
    } catch (_) {
      // FutureBuilder affiche l'erreur.
    }
  }

  void _open(Widget page) {
    setState(() {
      _currentPage = page;
      _selectedBottomIndex = -1;
    });
  }

  void _openMessages() {
    debugPrint('CLIC : OUVERTURE DE LA MESSAGERIE');

    setState(() {
      _currentPage = const MessagesParentPage();
      _selectedBottomIndex = 2;
    });

    _refreshUnreadMessages();
  }

  void _onBottomNavigation(
    int index,
    Map<String, dynamic> parent,
  ) {
    debugPrint('CLIC NAVIGATION : index = $index');

    setState(() {
      _selectedBottomIndex = index;

      switch (index) {
        case 0:
          // ACCUEIL
          _currentPage = null;
          break;

        case 1:
          // ENFANTS
          _currentPage = const EnfantsPage();
          break;

        case 2:
          // MESSAGES
          _currentPage = const MessagesParentPage();
          break;

        case 3:
          // PROFIL
          _currentPage = ProfilParentPage(
            parent: parent,
          );
          break;
      }
    });

    // Actualiser le compteur uniquement pour la messagerie.
    if (index == 2) {
      _refreshUnreadMessages();
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      title: 'Espace parent',
      color: _parentColor,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: _parentColor,
              ),
            );
          }

          if (snapshot.hasError) {
            return DashboardError(
              message: snapshot.error.toString(),
              retry: _refresh,
            );
          }

          final data = snapshot.data!;

          final parent = data['parent'] is Map
              ? Map<String, dynamic>.from(data['parent'] as Map)
              : <String, dynamic>{};

          final children = dashboardRecords(
            data,
            ['enfants'],
          );

          final name = [
            'nom',
            'postnom',
            'prenom',
          ]
              .map(
                (key) => dashboardText(
                  parent,
                  [key],
                  fallback: '',
                ),
              )
              .where((part) => part.isNotEmpty)
              .join(' ');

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
                          // HEADER
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xff1D7453),
                                  Color(0xff2D9971),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(9),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.school_rounded,
                                        color: Colors.white,
                                        size: 24,
                                      ),
                                    ),
                                    const Icon(
                                      Icons.waving_hand_rounded,
                                      color: Color(0xffF9D56E),
                                      size: 22,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Bonjour${name.isEmpty ? '' : ' $name'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                const Text(
                                  'Suivez la scolarité de vos enfants en toute simplicité.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // SECTION PRINCIPALE
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20,16,20,10,),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Mon espace',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xff25324B),
                                  ),
                                ),
                                Text(
                                  '4 services',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // GRILLE DES SERVICES
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            child: GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              childAspectRatio: 1.15,
                              children: [
                                _ParentDashboardTile(
                                  title: 'Mes enfants',
                                  icon: Icons.people_alt_rounded,
                                  color: _parentColor,
                                  onTap: () => _open(
                                    const EnfantsPage(),
                                  ),
                                ),
                                _ParentDashboardTile(
                                  title: 'Messagerie',
                                  icon: Icons.forum_rounded,
                                  color: const Color(0xff168CDB),
                                  onTap: _openMessages,
                                ),
                                _ParentDashboardTile(
                                  title: 'Mon profil',
                                  icon: Icons.account_circle_rounded,
                                  color: const Color(0xff159B78),
                                  onTap: () => _open(
                                    ProfilParentPage(
                                      parent: parent,
                                    ),
                                  ),
                                ),
                                _ParentDashboardTile(
                                  title: 'Suivi scolaire',
                                  icon: Icons.auto_graph_rounded,
                                  color: const Color(0xffE58A25),
                                  onTap: () => _open(
                                    const EnfantsPage(),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 22),

                          // CONSEIL / INFORMATION
                          Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                            ),
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: const Color(0xffF0F5F2),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xffDDEAE2),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xffDCEFE4),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.lightbulb_rounded,
                                    color: Color(0xff1D7453),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Le saviez-vous ?',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xff25324B),
                                        ),
                                      ),
                                      SizedBox(height: 6),
                                      Text(
                                        'Un suivi régulier de la scolarité '
                                        'contribue à accompagner vos enfants '
                                        'vers la réussite.',
                                        style: TextStyle(
                                          color: Color(0xff667085),
                                          fontSize: 12,
                                          height: 1.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 12),
                        ],
                      ),
                    ),
              ),

              // NAVIGATION BASSE
              _ParentBottomNavigation(
                selectedIndex: _selectedBottomIndex,
                unreadMessages: _unreadMessages,
                onTap: (index) {
                  _onBottomNavigation(
                    index,
                    parent,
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

// CARTE DES MODULES

class _ParentDashboardTile extends StatelessWidget {
  const _ParentDashboardTile({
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

class _ParentBottomNavigation extends StatelessWidget {
  const _ParentBottomNavigation({
    required this.selectedIndex,
    required this.unreadMessages,
    required this.onTap,
  });

  final int selectedIndex;
  final int unreadMessages;
  final ValueChanged<int> onTap;

  static const _items = [
    _BottomItem('Accueil', Icons.home_rounded),
    _BottomItem('Enfants', Icons.family_restroom_rounded),
    _BottomItem('Messages', Icons.chat_bubble_rounded),
    _BottomItem('Profil', Icons.person_rounded),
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
                                  ? _parentColor
                                  : const Color(0xff98A2B3),
                            ),
                            if (index == 2 && unreadMessages > 0)
                              Positioned(
                                right: -11,
                                top: -7,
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
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Text(
                                    unreadMessages > 99
                                        ? '99+'
                                        : unreadMessages.toString(),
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
                                ? _parentColor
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
