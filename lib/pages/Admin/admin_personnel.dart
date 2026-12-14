import 'package:flutter/material.dart';

import '../../api/mobile_api.dart';
import '../../models/admin_models.dart';
import '../../widgets/app_error.dart';
import 'admin_style.dart';

class AdminPersonnelPage extends StatefulWidget {
  const AdminPersonnelPage({super.key});

  @override
  State<AdminPersonnelPage> createState() => _AdminPersonnelPageState();
}

class _AdminPersonnelPageState extends State<AdminPersonnelPage> {
  final _api = MobileApi();
  late Future<_PersonnelData> _future;

  String _searchQuery = '';
  String? _selectedFonction;
  String? _selectedStatut;
  final _searchController = TextEditingController();

  static const Color primaryGreen = AdminStyle.primary;

  @override
  void initState() {
    super.initState();
    _future = _loadPersonnel();
  }

  Future<_PersonnelData> _loadPersonnel() async {
    final response = await _api.adminPersonnel(
      search: _searchQuery.isEmpty ? null : _searchQuery,
      fonction:
          _selectedFonction != null ? int.tryParse(_selectedFonction!) : null,
      statut: _selectedStatut,
    );

    // Convertit les statistiques en Map.
    // Une liste vide [] est normalisée en Map vide {}.
    Map<String, dynamic> readMap(dynamic value) {
      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }

      if (value is List && value.isEmpty) {
        return <String, dynamic>{};
      }

      throw FormatException(
        'Format de statistiques inattendu : ${value.runtimeType}',
      );
    }

    final total = (response['total'] as num?)?.toInt() ?? 0;

    final parFonction = readMap(response['parFonction']);
    final parEcole = readMap(response['parEcole']);

    final items = response['items'] as List<dynamic>? ?? [];

    final personnel = items
        .map((e) => AdminPersonnel.fromJson(
              Map<String, dynamic>.from(e as Map),
            ))
        .toList();

    return _PersonnelData(
      total: total,
      parFonction: parFonction,
      parEcole: parEcole,
      personnel: personnel,
    );
  }

  void _refresh() {
    setState(() => _future = _loadPersonnel());
  }

  void _search(String query) {
    setState(() => _searchQuery = query);
    _refresh();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminStyle.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: const Text('Personnel'),
        foregroundColor: AdminStyle.text,
      ),
      body: Column(
        children: [
          _buildSearchAndFilters(),
          Expanded(
            child: FutureBuilder<_PersonnelData>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: primaryGreen),
                  );
                }

                if (snapshot.hasError) {
                  return AppError(
                    message: snapshot.error.toString(),
                    onRetry: _refresh,
                  );
                }

                final data = snapshot.data!;

                if (data.personnel.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.people_outline_rounded,
                          size: 64,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun personnel trouvé',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async => _refresh(),
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      _buildStats(data),
                      const SizedBox(height: 16),
                      ..._buildPersonnelList(data.personnel),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          TextField(
            controller: _searchController,
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Rechercher par nom...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        _search('');
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xffE8EAED)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xffE8EAED)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedStatut,
                  hint: const Text('Statut'),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('Tous')),
                    DropdownMenuItem(value: '1', child: Text('Actif')),
                    DropdownMenuItem(value: '0', child: Text('Inactif')),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedStatut = value);
                    _refresh();
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Rafraîchir'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryGreen,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStats(data) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: primaryGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: primaryGreen.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total: ${data.total} personnes',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: primaryGreen,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: (data.parFonction as Map<String, dynamic>)
                .entries
                .map(
                  (e) => Chip(
                    label: Text('${e.key}: ${e.value}'),
                    backgroundColor: primaryGreen.withValues(alpha: 0.15),
                    labelStyle: const TextStyle(
                      color: primaryGreen,
                      fontWeight: FontWeight.w500,
                      fontSize: 12,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPersonnelList(List<AdminPersonnel> personnel) {
    return personnel.map((p) => _PersonnelCard(personnel: p)).toList();
  }
}

class _PersonnelCard extends StatelessWidget {
  const _PersonnelCard({required this.personnel});

  final AdminPersonnel personnel;

  @override
  Widget build(BuildContext context) {
    final statusColor = personnel.actif ? Colors.green : Colors.red;
    final statusIcon =
        personnel.actif ? Icons.check_circle_rounded : Icons.cancel_rounded;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AdminStyle.tint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: AdminStyle.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        personnel.nomComplet,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        personnel.fonction,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 20),
                    const SizedBox(height: 4),
                    Text(
                      personnel.actif ? 'Actif' : 'Inactif',
                      style: TextStyle(
                        fontSize: 11,
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              color: Colors.grey[100],
              height: 1,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _InfoRow(
                    icon: Icons.confirmation_number_rounded,
                    label: 'Matricule',
                    value: personnel.matricule,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _InfoRow(
                    icon: Icons.phone_rounded,
                    label: 'Téléphone',
                    value: personnel.telephone,
                  ),
                ),
              ],
            ),
            if (personnel.ecole != null) ...[
              const SizedBox(height: 8),
              _InfoRow(
                icon: Icons.school_rounded,
                label: 'École',
                value: personnel.ecole!.nom,
              ),
            ],
            if (personnel.compte) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.blue[100],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.account_circle_rounded,
                      size: 14,
                      color: Colors.blue[700],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Compte utilisateur',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.blue[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: Colors.grey[600],
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PersonnelData {
  final int total;
  final Map<String, dynamic> parFonction;
  final Map<String, dynamic> parEcole;
  final List<AdminPersonnel> personnel;

  _PersonnelData({
    required this.total,
    required this.parFonction,
    required this.parEcole,
    required this.personnel,
  });
}
