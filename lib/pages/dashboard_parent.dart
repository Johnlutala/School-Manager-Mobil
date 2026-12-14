import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import 'Admin/admin_style.dart';
import 'Parent/enfant.dart';
import 'Parent/message_parent.dart';
import 'Parent/profil_parent.dart';
import 'Parent/presence_parent.dart';
import 'dashboard_shell.dart';
import 'dart:async';

const _parentColor = AdminStyle.primary;

class DashboardParent extends StatefulWidget {
  const DashboardParent({super.key, this.api});

  final MobileApi? api;

  @override
  State<DashboardParent> createState() => _DashboardParentState();
}

class _DashboardParentState extends State<DashboardParent> {
  late final _api = widget.api ?? MobileApi();

  late Future<Map<String, dynamic>> _future;
  Future<List<_ParentPresence>>? _presenceFuture;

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
      _presenceFuture = null;
    });

    try {
      await request;
    } catch (_) {
      // FutureBuilder affiche l'erreur.
    }
  }

  Future<List<_ParentPresence>> _loadPresenceSummary() async {
    final today = DateTime.now();
    final data = await _api.parentPresenceReport(
      from: DateTime(today.year, today.month),
      to: DateTime(today.year, today.month, today.day),
    );
    final children = data['enfants'];
    if (children is! List) {
      throw const FormatException('Rapport de présence invalide.');
    }
    return children.map((item) {
      if (item is! Map ||
          item['nom'] is! String ||
          item['presences'] is! List) {
        throw const FormatException('Présences de l’enfant invalides.');
      }
      final records = item['presences'] as List;
      if (records.any((record) => record is! Map<String, dynamic>)) {
        throw const FormatException('Présence de l’enfant invalide.');
      }
      return _ParentPresence(
        name: item['nom'] as String,
        month: PresenceMonth(
          records: records.cast<Map<String, dynamic>>(),
          month: today,
          today: today,
        ),
      );
    }).toList();
  }

  void _openMessages() {
    debugPrint('CLIC : OUVERTURE DE LA MESSAGERIE');

    setState(() {
      _currentPage = MessagesParentPage(api: _api);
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
          _currentPage = EnfantsPage(api: _api);
          break;

        case 2:
          // MESSAGES
          _currentPage = MessagesParentPage(api: _api);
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

  void _showMenu(String name, Map<String, dynamic> parent) {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Menu parent',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        final width = MediaQuery.sizeOf(dialogContext).width;
        return Align(
          alignment: Alignment.centerLeft,
          child: Material(
            color: Colors.white,
            child: SizedBox(
              width: (width * 0.78).clamp(0.0, 300.0),
              height: double.infinity,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                      color: _parentColor,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const CircleAvatar(
                            radius: 27,
                            backgroundColor: Colors.white24,
                            child: Icon(Icons.person_outline,
                                color: Colors.white, size: 30),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            name.isEmpty ? 'Parent' : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text('Parent',
                              style: TextStyle(color: Colors.white70)),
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
                          for (var index = 0;
                              index < _ParentBottomNavigation._items.length;
                              index++)
                            ListTile(
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 20),
                              leading: Icon(
                                _ParentBottomNavigation._items[index].icon,
                                color: _parentColor,
                              ),
                              title: Text(
                                _ParentBottomNavigation._items[index].label,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: AdminStyle.text,
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded,
                                  color: AdminStyle.muted),
                              onTap: () {
                                Navigator.pop(dialogContext);
                                _onBottomNavigation(index, parent);
                              },
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'Manager School • Espace parent',
                        style: TextStyle(fontSize: 11, color: AdminStyle.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) =>
          SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DashboardShell(
      title: 'Espace parent',
      color: _parentColor,
      child: ColoredBox(
        color: const Color(0xffEEF2F7),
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

            _presenceFuture ??= _loadPresenceSummary();

            return Column(
              children: [
                Expanded(
                  child: _currentPage ??
                      RefreshIndicator(
                        color: _parentColor,
                        onRefresh: _refresh,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
                          children: [
                            Row(
                              children: [
                                Tooltip(
                                  message: 'Menu parent',
                                  child: Material(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(13),
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(13),
                                      onTap: () => _showMenu(name, parent),
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(13),
                                          border: Border.all(
                                              color: AdminStyle.border),
                                        ),
                                        child: const Icon(Icons.menu_rounded,
                                            color: _parentColor, size: 25),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('MANAGER SCHOOL',
                                          style: TextStyle(
                                            color: _parentColor,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.2,
                                          )),
                                      SizedBox(height: 3),
                                      Text('Espace parent',
                                          style: TextStyle(
                                              color: AdminStyle.muted,
                                              fontSize: 11)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Tableau de bord',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w800,
                                color: AdminStyle.text,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              name.isEmpty
                                  ? 'Bienvenue dans votre espace.'
                                  : 'Bienvenue dans votre espace, $name.',
                              style: const TextStyle(
                                color: AdminStyle.muted,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 26),
                            GridView.count(
                              crossAxisCount: 2,
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                              mainAxisExtent: 100 *
                                  MediaQuery.textScalerOf(context)
                                      .scale(1)
                                      .clamp(1.0, 1.8),
                              children: [
                                _ParentDashboardTile(
                                  title: 'Mes enfants',
                                  subtitle: 'Dossiers scolaires',
                                  icon: Icons.people_outline,
                                  onTap: () => _onBottomNavigation(1, parent),
                                ),
                                _ParentDashboardTile(
                                  title: 'Messagerie',
                                  subtitle: 'Contacter la direction',
                                  icon: Icons.chat_bubble_outline,
                                  onTap: _openMessages,
                                ),
                                _ParentDashboardTile(
                                  title: 'Mon profil',
                                  subtitle: 'Informations personnelles',
                                  icon: Icons.person_outline,
                                  onTap: () => _onBottomNavigation(3, parent),
                                ),
                                _ParentDashboardTile(
                                  title: 'Suivi scolaire',
                                  subtitle: 'Présences et résultats',
                                  icon: Icons.menu_book_outlined,
                                  onTap: () => _onBottomNavigation(1, parent),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'Présences de vos enfants',
                              style: TextStyle(
                                color: AdminStyle.text,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FutureBuilder<List<_ParentPresence>>(
                              future: _presenceFuture,
                              builder: (context, presenceSnapshot) {
                                if (presenceSnapshot.connectionState !=
                                    ConnectionState.done) {
                                  return const Center(
                                    child: CircularProgressIndicator(
                                        color: _parentColor),
                                  );
                                }
                                if (presenceSnapshot.hasError) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Impossible de charger les présences : '
                                        '${presenceSnapshot.error}',
                                      ),
                                      TextButton(
                                        onPressed: () => setState(() {
                                          _presenceFuture =
                                              _loadPresenceSummary();
                                        }),
                                        child: const Text('Réessayer'),
                                      ),
                                    ],
                                  );
                                }
                                final summaries = presenceSnapshot.data!;
                                if (summaries.isEmpty) {
                                  return const Text(
                                    'Aucun enfant associé à votre compte.',
                                    style: TextStyle(color: AdminStyle.muted),
                                  );
                                }
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (final summary in summaries) ...[
                                      Text(
                                        summary.name.isEmpty
                                            ? 'Élève'
                                            : summary.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: AdminStyle.text,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      PresenceSummary(month: summary.month),
                                      const SizedBox(height: 14),
                                    ],
                                  ],
                                );
                              },
                            ),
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
      ),
    );
  }
}

class _ParentPresence {
  const _ParentPresence({required this.name, required this.month});

  final String name;
  final PresenceMonth month;
}

// CARTE DES MODULES

class _ParentDashboardTile extends StatelessWidget {
  const _ParentDashboardTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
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
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: AdminStyle.tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 21, color: _parentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AdminStyle.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AdminStyle.muted,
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
