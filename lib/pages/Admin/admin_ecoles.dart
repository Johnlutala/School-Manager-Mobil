
import 'package:flutter/material.dart';

import '../../api/mobile_api.dart';
import '../../models/admin_models.dart';
import '../../widgets/app_error.dart';
import 'admin_classe_eleves.dart';
import 'admin_style.dart';

class AdminEcolesPage extends StatefulWidget {
  const AdminEcolesPage({super.key, this.api});

  final MobileApi? api;

  @override
  State<AdminEcolesPage> createState() => _AdminEcolesPageState();
}

class _AdminEcolesPageState extends State<AdminEcolesPage> {
  late final _api = widget.api ?? MobileApi();
  late Future<List<AdminSchool>> _future;

  static const Color navy = Color(0xFF193B64);
  static const Color background = Color(0xFFEEF2F7);
  static const Color muted = Color(0xFF718096);

  @override
  void initState() {
    super.initState();
    _future = _loadEcoles();
  }

  Future<List<AdminSchool>> _loadEcoles() async {
    final response = await _api.adminEcoles();
    final rawItems = response['data'];

    if (rawItems is! List) {
      throw const FormatException('La liste des écoles est invalide.');
    }

    return rawItems.map((e) {
      if (e is! Map) {
        throw const FormatException('Format école invalide.');
      }

      return AdminSchool.fromJson(Map<String, dynamic>.from(e));
    }).toList();
  }

  Future<void> _refresh() async {
    setState(() => _future = _loadEcoles());
    await _future;
  }

  void _openEcole(AdminSchool ecole) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _EcoleDetailsPage(ecole: ecole, api: _api),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Gestion des écoles',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            Text(
              'Vue générale des établissements',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<AdminSchool>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: navy),
            );
          }

          if (snapshot.hasError) {
            return AppError(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }

          final ecoles = snapshot.data ?? [];

          if (ecoles.isEmpty) {
            return _EmptyState(onRefresh: _refresh);
          }

          final totalEleves = ecoles.fold<int>(
            0,
            (sum, e) => sum + e.eleves,
          );
          final totalEnseignants = ecoles.fold<int>(
            0,
            (sum, e) => sum + e.enseignants,
          );

          return RefreshIndicator(
            onRefresh: _refresh,
            color: navy,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              children: [
                _OverviewCard(
                  totalEcoles: ecoles.length,
                  totalEleves: totalEleves,
                  totalEnseignants: totalEnseignants,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Établissements',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                    ),
                    Text(
                      '${ecoles.length} école(s)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ...ecoles.map(
                  (ecole) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _EcoleCard(
                      ecole: ecole,
                      onTap: () => _openEcole(ecole),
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
}

// ============================================================
// VUE GÉNÉRALE
// ============================================================

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.totalEcoles,
    required this.totalEleves,
    required this.totalEnseignants,
  });

  final int totalEcoles;
  final int totalEleves;
  final int totalEnseignants;

  @override
  
@override
Widget build(BuildContext context) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF193B64), Color(0xFF285783)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF193B64).withValues(alpha: 0.15),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: _OverviewItem(
            icon: Icons.account_balance_rounded,
            value: totalEcoles,
            label: 'Écoles',
          ),
        ),
        Container(width: 1, height: 42, color: Colors.white24),
        Expanded(
          child: _OverviewItem(
            icon: Icons.groups_rounded,
            value: totalEleves,
            label: 'Élèves',
          ),
        ),
        Container(width: 1, height: 42, color: Colors.white24),
        Expanded(
          child: _OverviewItem(
            icon: Icons.co_present_rounded,
            value: totalEnseignants,
            label: 'Enseignants',
          ),
        ),
      ],
    ),
  );
}

}

class _OverviewItem extends StatelessWidget {
  const _OverviewItem({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 21),
          const SizedBox(width: 9),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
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

// ============================================================
// CARTE ÉCOLE
// ============================================================

class _EcoleCard extends StatelessWidget {
  const _EcoleCard({
    required this.ecole,
    required this.onTap,
  });

  final AdminSchool ecole;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE0E7EF)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3EBF5),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.school_rounded,
                      color: Color(0xFF193B64),
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ecole.nom,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF1E293B),
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${ecole.eleves} élèves • ${ecole.enseignants} enseignants',
                          style: const TextStyle(
                            color: Color(0xFF718096),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Color(0xFF94A3B8),
                    size: 15,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(height: 1, color: const Color(0xFFE8EDF3)),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: _SchoolStat(
                      icon: Icons.groups_rounded,
                      value: ecole.eleves,
                      label: 'Élèves',
                    ),
                  ),
                  Expanded(
                    child: _SchoolStat(
                      icon: Icons.co_present_rounded,
                      value: ecole.enseignants,
                      label: 'Enseignants',
                    ),
                  ),
                  Expanded(
                    child: _SchoolStat(
                      icon: Icons.badge_rounded,
                      value: ecole.personnel,
                      label: 'Personnel',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SchoolStat extends StatelessWidget {
  const _SchoolStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 19, color: const Color(0xFF526D8C)),
        const SizedBox(height: 6),
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF253B55),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Color(0xFF718096),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DÉTAILS D'UNE ÉCOLE
// ============================================================

class _EcoleDetailsPage extends StatefulWidget {
  const _EcoleDetailsPage({
    required this.ecole,
    required this.api,
  });

  final AdminSchool ecole;
  final MobileApi api;

  @override
  State<_EcoleDetailsPage> createState() => _EcoleDetailsPageState();
}

class _EcoleDetailsPageState extends State<_EcoleDetailsPage> {
  static const Color navy = Color(0xFF193B64);

  late Future<_RepartitionData> _future;
  String _selectedTab = 'classes';

  @override
  void initState() {
    super.initState();
    _future = _loadRepartition();
  }

  Future<_RepartitionData> _loadRepartition() async {
    final classesResponse = await widget.api.adminClasses(widget.ecole.id);
    final optionsResponse = await widget.api.adminOptions(widget.ecole.id);

    return _RepartitionData(
      classes: _parseRepartition(classesResponse, 'classes')
        ..sort(_compareClasses),
      options: _parseRepartition(optionsResponse, 'options'),
    );
  }

  int _compareClasses(AdminClassRepartition a, AdminClassRepartition b) {
    int niveau(String nom) {
      final normalized = nom.toLowerCase().replaceAll(RegExp(r'\s+'), '');
      final match = RegExp(r'^([1-478])(?:e|è|é|ème|eme)?')
          .firstMatch(normalized);

      if (match == null) return 100;

      final number = int.parse(match.group(1)!);
      if (number == 7) return 0;
      if (number == 8) return 1;
      return number + 1;
    }

    final order = niveau(a.nom).compareTo(niveau(b.nom));

    return order != 0
        ? order
        : a.nom.toLowerCase().compareTo(b.nom.toLowerCase());
  }

  List<AdminClassRepartition> _parseRepartition(
    Map<String, dynamic> response,
    String type,
  ) {
    dynamic rawItems = response['items'];

    if (rawItems == null && response['data'] is Map) {
      final nested = Map<String, dynamic>.from(response['data'] as Map);
      rawItems = nested['items'];
    }

    if (rawItems is! List) {
      throw FormatException('La réponse API des $type est invalide.');
    }

    return rawItems.map((item) {
      if (item is! Map) {
        throw FormatException('Format $type invalide.');
      }

      return AdminClassRepartition.fromJson(
        Map<String, dynamic>.from(item),
      );
    }).toList();
  }

  Future<void> _refresh() async {
    setState(() => _future = _loadRepartition());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEEF2F7),
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.ecole.nom,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          _buildHeader(),
          _buildTabs(),
          Expanded(
            child: FutureBuilder<_RepartitionData>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: navy),
                  );
                }

                if (snapshot.hasError) {
                  return AppError(
                    message: snapshot.error.toString(),
                    onRetry: _refresh,
                  );
                }

                final data = snapshot.data!;
                final items = _selectedTab == 'classes'
                    ? data.classes
                    : data.options;

                if (items.isEmpty) {
                  return _EmptyState(
                    message: _selectedTab == 'classes'
                        ? 'Aucune classe disponible'
                        : 'Aucune option disponible',
                    onRefresh: _refresh,
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  color: navy,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _RepartitionCard(
                          item: item,
                          onTap: _selectedTab == 'classes'
                              ? () {
                                  Navigator.of(context).push<void>(
                                    MaterialPageRoute(
                                      builder: (_) => AdminClasseElevesPage(
                                        api: widget.api,
                                        ecole: widget.ecole,
                                        classe: item,
                                      ),
                                    ),
                                  );
                                }
                              : null,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: const Color(0xFF193B64),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Expanded(
              child: _DetailStat(
                icon: Icons.groups_rounded,
                value: widget.ecole.eleves,
                label: 'Élèves',
              ),
            ),
            Expanded(
              child: _DetailStat(
                icon: Icons.co_present_rounded,
                value: widget.ecole.enseignants,
                label: 'Enseignants',
              ),
            ),
            Expanded(
              child: _DetailStat(
                icon: Icons.badge_rounded,
                value: widget.ecole.personnel,
                label: 'Personnel',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              label: 'Classes',
              isSelected: _selectedTab == 'classes',
              onTap: () => setState(() => _selectedTab = 'classes'),
            ),
          ),
          Expanded(
            child: _TabButton(
              label: 'Options',
              isSelected: _selectedTab == 'options',
              onTap: () => setState(() => _selectedTab = 'options'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 21),
        const SizedBox(height: 7),
        Text(
          '$value',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
        ),
      ],
    );
  }
}

// ============================================================
// ONGLETS
// ============================================================

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected
                  ? const Color(0xFF193B64)
                  : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected
                  ? const Color(0xFF193B64)
                  : const Color(0xFF718096),
              fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CARTE CLASSE / OPTION
// ============================================================

class _RepartitionCard extends StatelessWidget {
  const _RepartitionCard({
    required this.item,
    this.onTap,
  });

  final AdminClassRepartition item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final taux = item.tauxPaiement.clamp(0.0, 100.0);
    final tauxPercent = item.tauxPaiement.toStringAsFixed(1);

    final tauxColor = taux >= 80
        ? const Color(0xFF16865B)
        : taux >= 50
            ? const Color(0xFFD18A26)
            : const Color(0xFFC94D4D);

    return Material(
      color: const Color(0xFFF8FAFC),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE0E7EF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6EDF5),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      onTap == null
                          ? Icons.category_rounded
                          : Icons.class_rounded,
                      color: const Color(0xFF193B64),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.nom,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF253B55),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '${item.elevesPayes}/${item.eleves} élèves payés',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF718096),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: tauxColor.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$tauxPercent%',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: tauxColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 17),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: taux / 100,
                  minHeight: 7,
                  backgroundColor: const Color(0xFFE3E9F0),
                  valueColor: AlwaysStoppedAnimation<Color>(tauxColor),
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Totaux encaissés',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF718096),
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 9),
              if (item.encaisse.isEmpty)
                const Text(
                  'Aucun encaissement',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 11,
                  ),
                )
              else
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: item.encaisse.entries.map((e) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9EFF6),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        '${e.value} ${e.key}',
                        style: const TextStyle(
                          color: Color(0xFF294C70),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// ÉTAT VIDE
// ============================================================

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    this.message = 'Aucune école enregistrée',
    this.onRefresh,
  });

  final String message;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: Color(0xFFE3EBF5),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.school_outlined,
              size: 36,
              color: Color(0xFF193B64),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Les données apparaîtront ici.',
            style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
          ),
          if (onRefresh != null) ...[
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Actualiser'),
            ),
          ],
        ],
      ),
    );
  }
}

// ============================================================
// DONNÉES
// ============================================================

class _RepartitionData {
  final List<AdminClassRepartition> classes;
  final List<AdminClassRepartition> options;

  _RepartitionData({
    required this.classes,
    required this.options,
  });
}
