import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../api/mobile_api.dart';
import '../../models/admin_models.dart';
import '../../widgets/app_error.dart';
import 'admin_style.dart';

class AdminFinancesPage extends StatefulWidget {
  const AdminFinancesPage({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<AdminFinancesPage> createState() => _AdminFinancesPageState();
}

class _AdminFinancesPageState extends State<AdminFinancesPage> {
  final _api = MobileApi();
  late Future<List<AdminFinanceMovement>> _future;
  late Future<List<AdminFinanceMovement>> _recentMovementsFuture;
  late Future<Map<String, dynamic>> _ecolesFuture;

  String _selectedSens = 'tous';
  String _selectedDevise = 'USD';
  int? _selectedEcoleId;
  DateTime? _dateFrom;
  DateTime? _dateTo;
  int _currentPage = 1;
  static const int _pageSize = 30;

  static const Color primaryGreen = AdminStyle.primary;
  static const Color successGreen = Color(0xff27ae60);
  static const Color errorRed = Color(0xffe74c3c);

  @override
  void initState() {
    super.initState();

    _ecolesFuture = _api.adminEcoles();

    _future = _loadMovements();

    _recentMovementsFuture = _loadRecentMovements();
  }

  Future<List<AdminFinanceMovement>> _loadRecentMovements() async {
    try {
      final response = await _api.adminFinanceMouvements(
        schoolId: _selectedEcoleId,
        page: 1,
        limite: 3,
      );

      final items = response['items'] as List<dynamic>? ?? [];

      final movements = items
          .map(
            (e) => AdminFinanceMovement.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList();

      movements.sort((a, b) {
        final dateA = DateTime.tryParse(a.date) ?? DateTime(2000);
        final dateB = DateTime.tryParse(b.date) ?? DateTime(2000);
        return dateB.compareTo(dateA);
      });

      return movements;
    } catch (e) {
      debugPrint('Erreur chargement historique récent : $e');
      return [];
    }
  }

  Future<List<AdminFinanceMovement>> _loadMovements() async {
    try {
      final response = await _api.adminFinanceMouvements(
        schoolId: _selectedEcoleId,
        devise: _selectedDevise,
        sens: _selectedSens == 'tous' ? null : _selectedSens,
        du: _dateFrom != null
            ? DateFormat('yyyy-MM-dd').format(_dateFrom!)
            : null,
        au: _dateTo != null ? DateFormat('yyyy-MM-dd').format(_dateTo!) : null,
        page: _currentPage,
        limite: _pageSize,
      );

      final items = response['items'] as List<dynamic>? ?? [];
      return items
          .map((e) => AdminFinanceMovement.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: errorRed),
        );
      }
      return [];
    }
  }

  void _refresh() {
    _currentPage = 1;

    setState(() {
      _future = _loadMovements();
      _recentMovementsFuture = _loadRecentMovements();
    });
  }

  void _changeDevise(String newDevise) {
    setState(() {
      _selectedDevise = newDevise;
      _currentPage = 1;
      _future = _loadMovements();
    });
  }

  void _changeEcole(int? ecoleId) {
    setState(() {
      _selectedEcoleId = ecoleId;
      _currentPage = 1;
      _future = _loadMovements();
      _recentMovementsFuture = _loadRecentMovements();
    });
  }

  Future<void> _selectDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateFrom != null && _dateTo != null
          ? DateTimeRange(start: _dateFrom!, end: _dateTo!)
          : null,
    );

    if (picked != null) {
      setState(() {
        _dateFrom = picked.start;
        _dateTo = picked.end;
        _refresh();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminStyle.background,
      appBar: widget.embedded
          ? null
          : AppBar(
              elevation: 0,
              backgroundColor: Colors.white,
              title: const Text('Mouvements financiers'),
              foregroundColor: AdminStyle.text,
            ),
      body: Column(
        children: [
          _buildBalanceCard(),
          _buildFilterBar(),
          Expanded(
            child: FutureBuilder<List<AdminFinanceMovement>>(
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

                final movements = snapshot.data ?? [];

                if (movements.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long_rounded,
                          size: 64,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun mouvement',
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

                // Afficher les premiers mouvements
                return RefreshIndicator(
                  onRefresh: () async => _refresh(),
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      // Section Historique
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Historique',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey,
                              ),
                            ),
                            GestureDetector(
                              onTap: _showFullHistoryModal,
                              child: Text(
                                'Voir plus (${movements.length})',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: primaryGreen,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Afficher les 3 premiers mouvements
                      FutureBuilder<List<AdminFinanceMovement>>(
                        future: _recentMovementsFuture,
                        builder: (context, recentSnapshot) {
                          if (recentSnapshot.connectionState !=
                              ConnectionState.done) {
                            return const Center(
                              child: CircularProgressIndicator(
                                  color: primaryGreen),
                            );
                          }

                          final recentMovements = recentSnapshot.data ?? [];

                          if (recentMovements.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: Text('Aucune opération récente'),
                              ),
                            );
                          }

                          return Column(
                            children: recentMovements
                                .map((m) => _FinanceMovementCard(movement: m))
                                .toList(),
                          );
                        },
                      ),
                      if (movements.length > 3)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Center(
                            child: OutlinedButton.icon(
                              onPressed: _showFullHistoryModal,
                              icon: const Icon(Icons.arrow_forward_rounded),
                              label: const Text('Afficher tout'),
                            ),
                          ),
                        ),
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

  Widget _buildBalanceCard() {
    return FutureBuilder<List<AdminFinanceMovement>>(
      future: _future,
      builder: (context, snapshot) {
        double totalIn = 0;
        double totalOut = 0;

        if (snapshot.hasData) {
          for (var movement in snapshot.data ?? []) {
            final montant = double.tryParse(
                  movement.montant.toString().replaceAll(',', '.'),
                ) ??
                0.0;

            if (movement.sens == 'entree') {
              totalIn += montant;
            } else if (movement.sens == 'sortie') {
              totalOut += montant;
            }
          }
        }

        final total = totalIn - totalOut;

        return FutureBuilder<Map<String, dynamic>>(
          future: _ecolesFuture,
          builder: (context, ecoleSnapshot) {
            debugPrint('ÉCOLES - hasData: ${ecoleSnapshot.hasData}');
            debugPrint('ÉCOLES - data: ${ecoleSnapshot.data}');
            debugPrint('ÉCOLES - error: ${ecoleSnapshot.error}');

            String ecoleDisplay = 'Toutes écoles';

            if (_selectedEcoleId != null && ecoleSnapshot.hasData) {
              final ecoles =
                  ecoleSnapshot.data?['data'] as List<dynamic>? ?? [];
              for (final ecole in ecoles) {
                if (ecole['id'] == _selectedEcoleId) {
                  ecoleDisplay = ecole['nom'] as String? ?? 'École';
                  break;
                }
              }
            }

            return GestureDetector(
              onTap: () => _changeDevise(
                _selectedDevise == 'USD' ? 'CDF' : 'USD',
              ),
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AdminStyle.primary,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.school_rounded,
                                  color: Colors.white, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'CAISSE - $ecoleDisplay',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                if (_selectedEcoleId != null &&
                                    snapshot.hasData &&
                                    snapshot.data!.isNotEmpty)
                                  Text(
                                    'Dernière opération: ${DateFormat('dd/MM/yyyy').format(DateTime.now())}',
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 9,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Text(
                                _selectedDevise,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xff1a3a52),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right_rounded,
                                  size: 14, color: primaryGreen),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          NumberFormat('#,###.##', 'fr_FR').format(total),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _selectedDevise,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(Icons.arrow_downward_rounded,
                                  color: successGreen, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                '+${NumberFormat('#,###.##', 'fr_FR').format(totalIn)}',
                                style: const TextStyle(
                                  color: successGreen,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const Icon(Icons.arrow_upward_rounded,
                                  color: errorRed, size: 18),
                              const SizedBox(width: 6),
                              Text(
                                '-${NumberFormat('#,###.##', 'fr_FR').format(totalOut)}',
                                style: const TextStyle(
                                  color: errorRed,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildFilterBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          // Première ligne: Sélection d'école + Navigateur devise
          Row(
            children: [
              Expanded(
                flex: 2,
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _ecolesFuture,
                  builder: (context, snapshot) {
                    List<DropdownMenuItem<int?>> items = [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('Toutes les écoles'),
                      ),
                    ];

                    if (snapshot.hasData) {
                      final ecoles =
                          snapshot.data?['data'] as List<dynamic>? ?? [];
                      for (final ecole in ecoles) {
                        final id = ecole['id'] as int?;
                        final nom = ecole['nom'] as String?;
                        if (id != null && nom != null) {
                          items.add(
                            DropdownMenuItem<int?>(
                              value: id,
                              child: Text(nom),
                            ),
                          );
                        }
                      }
                    }

                    return DropdownButtonFormField<int?>(
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.school_rounded,
                            color: primaryGreen),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      initialValue: _selectedEcoleId,
                      items: items,
                      onChanged: _changeEcole,
                      isExpanded: true,
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Navigateur devise avec symbole >
              GestureDetector(
                onTap: () => _changeDevise(
                  _selectedDevise == 'USD' ? 'CDF' : 'USD',
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[300]!),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: primaryGreen,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _selectedDevise,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.chevron_right_rounded,
                          size: 20, color: primaryGreen),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Deuxième ligne: Filtres supplémentaires

          // Deuxième ligne : Filtres supplémentaires
          
        ],
      ),
    );
  }

  Future<void> _showFullHistoryModal() async {
    List<AdminFinanceMovement> allMovements = [];

    try {
      final response = await _api.adminFinanceMouvements(
        schoolId: _selectedEcoleId,
        // Ne pas préciser devise : récupérer USD et CDF.
        page: 1,
        limite: 100,
      );

      final items = response['items'] as List<dynamic>? ?? [];

      allMovements = items
          .map((e) => AdminFinanceMovement.fromJson(
                e as Map<String, dynamic>,
              ))
          .toList();

      allMovements.sort((a, b) {
        final dateA = DateTime.tryParse(a.date) ?? DateTime(2000);
        final dateB = DateTime.tryParse(b.date) ?? DateTime(2000);
        return dateB.compareTo(dateA);
      });
    } catch (e) {
      debugPrint('Erreur historique complet : $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Impossible de charger l’historique : $e')),
      );
      return;
    }

    if (!mounted) return;

    String filterDevise = _selectedDevise;
    String filterSens = 'tous';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            var filtered = allMovements.where((m) {
              bool match = true;
              if (filterSens != 'tous') match = match && m.sens == filterSens;
              match = match && m.devise == filterDevise;
              return match;
            }).toList();

            return DraggableScrollableSheet(
              expand: false,
              builder: (context, scrollController) {
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: primaryGreen,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Historique complet',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: const Icon(Icons.close_rounded,
                                color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                    // Filtres du modal

                    Container(
                      padding: const EdgeInsets.all(12),
                      color: Colors.grey[50],
                      child: Row(
                        children: [
                          // Filtre Devise
                          SizedBox(
                            width: 100,
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              initialValue: filterDevise,
                              items: const [
                                DropdownMenuItem(
                                  value: 'USD',
                                  child: Text('USD'),
                                ),
                                DropdownMenuItem(
                                  value: 'CDF',
                                  child: Text('CDF'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setModalState(() => filterDevise = value);
                                }
                              },
                            ),
                          ),

                          const SizedBox(width: 12),

                          // Filtre Sens
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              isExpanded: true,
                              decoration: InputDecoration(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 8,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              initialValue: filterSens,
                              items: const [
                                DropdownMenuItem(
                                  value: 'tous',
                                  child: Text('Tous'),
                                ),
                                DropdownMenuItem(
                                  value: 'entree',
                                  child: Text('Entrées'),
                                ),
                                DropdownMenuItem(
                                  value: 'sortie',
                                  child: Text('Sorties'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setModalState(() => filterSens = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Liste des mouvements filtrés
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                'Aucun mouvement',
                                style: TextStyle(color: Colors.grey[600]),
                              ),
                            )
                          : ListView.builder(
                              controller: scrollController,
                              padding: const EdgeInsets.all(8),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) =>
                                  _FinanceMovementCard(
                                      movement: filtered[index]),
                            ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _FinanceMovementCard extends StatelessWidget {
  const _FinanceMovementCard({required this.movement});

  final AdminFinanceMovement movement;
  static const Map<String, Color> sensColors = {
    'entree': Color(0xff27AE60),
    'sortie': Color(0xffE74C3C),
  };

  @override
  Widget build(BuildContext context) {
    final color = sensColors[movement.sens] ?? Colors.grey;
    final icon = movement.sens == 'entree'
        ? Icons.arrow_downward_rounded
        : Icons.arrow_upward_rounded;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(
            left: BorderSide(color: color, width: 4),
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        movement.nature,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        movement.libelle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                    Text(
                      '${movement.montant} ${movement.devise}',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: color,
                      ),
                    ),
                    Text(
                      _formatDate(movement.date),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (movement.ecole != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  movement.ecole!.nom,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[700],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy HH:mm').format(date);
    } catch (_) {
      return dateStr;
    }
  }
}
