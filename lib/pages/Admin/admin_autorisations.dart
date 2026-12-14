import 'package:flutter/material.dart';

import '../../api/mobile_api.dart';
import '../../models/admin_models.dart';
import '../../widgets/app_error.dart';
import 'admin_style.dart';

class AdminAutorisationsPage extends StatefulWidget {
  const AdminAutorisationsPage({super.key});

  @override
  State<AdminAutorisationsPage> createState() => _AdminAutorisationsPageState();
}

class _AdminAutorisationsPageState extends State<AdminAutorisationsPage> {
  final _api = MobileApi();
  late Future<List<AdminAutorisation>> _future;

  String _selectedStatut = 'tous';
  String _selectedType = 'tous';

  static const Color primaryGreen = AdminStyle.primary;

  @override
  void initState() {
    super.initState();
    _future = _loadAutorisations();
  }

  Future<List<AdminAutorisation>> _loadAutorisations() async {
    final response = await _api.adminAutorisations(
      statut: _selectedStatut == 'tous' ? null : _selectedStatut,
      type: _selectedType == 'tous' ? null : _selectedType,
    );

    final items = response as List<dynamic>? ?? [];
    return items
        .map((e) => AdminAutorisation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void _refresh() {
    setState(() => _future = _loadAutorisations());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminStyle.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        title: const Text('Autorisations de paie'),
        foregroundColor: AdminStyle.text,
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: FutureBuilder<List<AdminAutorisation>>(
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

                final autorisations = snapshot.data ?? [];

                if (autorisations.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 64,
                          color: Colors.grey[300],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Aucune autorisation',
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
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: autorisations.length,
                    itemBuilder: (context, index) => _AutorisationCard(
                      autorisation: autorisations[index],
                      onDecision: _refresh,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateDialog(),
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nouvelle'),
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedStatut,
              items: const [
                DropdownMenuItem(value: 'tous', child: Text('Tous')),
                DropdownMenuItem(value: 'attente', child: Text('En attente')),
                DropdownMenuItem(value: 'validee', child: Text('Validées')),
                DropdownMenuItem(value: 'rejetee', child: Text('Rejetées')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedStatut = value);
                  _refresh();
                }
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedType,
              items: const [
                DropdownMenuItem(value: 'tous', child: Text('Tous types')),
                DropdownMenuItem(value: 'salaire', child: Text('Salaire')),
                DropdownMenuItem(
                    value: 'decaissement', child: Text('Décaissement')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedType = value);
                  _refresh();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showCreateDialog() {
    showDialog(
      context: context,
      builder: (context) => _CreateAutorisationDialog(
        onCreated: _refresh,
      ),
    );
  }
}

class _AutorisationCard extends StatefulWidget {
  const _AutorisationCard({
    required this.autorisation,
    required this.onDecision,
  });

  final AdminAutorisation autorisation;
  final VoidCallback onDecision;

  @override
  State<_AutorisationCard> createState() => _AutorisationCardState();
}

class _AutorisationCardState extends State<_AutorisationCard> {
  final _api = MobileApi();
  bool _isLoading = false;

  static const Map<String, Color> statutColors = {
    'attente': Color(0xffF39C12),
    'validee': Color(0xff27AE60),
    'rejetee': Color(0xffE74C3C),
  };

  @override
  Widget build(BuildContext context) {
    final color = statutColors[widget.autorisation.statut] ?? Colors.grey;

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
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    _getIcon(),
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.autorisation.type == 'salaire'
                            ? 'Demande de salaire'
                            : 'Demande de décaissement',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      if (widget.autorisation.mois != null)
                        Text(
                          'Mois: ${widget.autorisation.mois}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      if (widget.autorisation.libelle != null)
                        Text(
                          widget.autorisation.libelle!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${widget.autorisation.montant} ${widget.autorisation.devise}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _getStatutLabel(),
                        style: TextStyle(
                          fontSize: 10,
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(color: Colors.grey[100], height: 1),
            const SizedBox(height: 10),
            if (widget.autorisation.ecole != null) ...[
              _InfoRow(
                icon: Icons.school_rounded,
                label: 'École',
                value: widget.autorisation.ecole!.nom,
              ),
              const SizedBox(height: 8),
            ],
            if (widget.autorisation.beneficiaire != null) ...[
              _InfoRow(
                icon: Icons.person_rounded,
                label: 'Bénéficiaire',
                value: widget.autorisation.beneficiaire!,
              ),
              const SizedBox(height: 8),
            ],
            if (widget.autorisation.statut == 'attente') ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : () => _decide(true),
                      icon: _isLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  Colors.grey[600],
                                ),
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: const Text('Valider'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : () => _decide(false),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Refuser'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (widget.autorisation.motif != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_rounded,
                      size: 16,
                      color: Colors.red[700],
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.autorisation.motif!,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.red[700],
                        ),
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

  IconData _getIcon() {
    switch (widget.autorisation.type) {
      case 'salaire':
        return Icons.attach_money_rounded;
      case 'decaissement':
        return Icons.trending_down_rounded;
      default:
        return Icons.check_circle_rounded;
    }
  }

  String _getStatutLabel() {
    switch (widget.autorisation.statut) {
      case 'attente':
        return 'En attente';
      case 'validee':
        return 'Validée';
      case 'rejetee':
        return 'Rejetée';
      default:
        return widget.autorisation.statut;
    }
  }

  Future<void> _decide(bool valider) async {
    setState(() => _isLoading = true);

    try {
      await _api.decideAdminAutorisation(
        autorisationId: widget.autorisation.id,
        decision: valider ? 'valider' : 'refuser',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              valider ? 'Autorisation validée' : 'Autorisation rejetée',
            ),
            backgroundColor: valider ? Colors.green : Colors.red,
          ),
        );
        widget.onDecision();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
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

class _CreateAutorisationDialog extends StatefulWidget {
  const _CreateAutorisationDialog({required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_CreateAutorisationDialog> createState() =>
      _CreateAutorisationDialogState();
}

class _CreateAutorisationDialogState extends State<_CreateAutorisationDialog> {
  final _api = MobileApi();
  late final TextEditingController _montantController;
  late final TextEditingController _libelleController;

  String _selectedType = 'salaire';
  int? _selectedEcoleId;
  List<AdminSchool> _ecoles = [];
  bool _isLoadingEcoles = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _montantController = TextEditingController();
    _libelleController = TextEditingController();
    _loadEcoles();
  }

  Future<void> _loadEcoles() async {
    try {
      final response = await _api.adminEcoles();
      final items = response as List<dynamic>? ?? [];
      setState(() {
        _ecoles = items
            .map((e) => AdminSchool.fromJson(e as Map<String, dynamic>))
            .toList();
        _isLoadingEcoles = false;
        // Sélectionner la première école par défaut
        if (_ecoles.isNotEmpty) {
          _selectedEcoleId = _ecoles[0].id;
        }
      });
    } catch (e) {
      setState(() => _isLoadingEcoles = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du chargement des écoles: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _montantController.dispose();
    _libelleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Créer une autorisation'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              initialValue: _selectedType,
              items: const [
                DropdownMenuItem(value: 'salaire', child: Text('Salaire')),
                DropdownMenuItem(
                    value: 'decaissement', child: Text('Décaissement')),
              ],
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedType = value);
                }
              },
              decoration: const InputDecoration(
                labelText: 'Type',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoadingEcoles)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: CircularProgressIndicator(),
              )
            else if (_ecoles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8.0),
                child: Text('Aucune école disponible'),
              )
            else
              DropdownButtonFormField<int>(
                initialValue: _selectedEcoleId,
                items: _ecoles
                    .map((ecole) => DropdownMenuItem(
                          value: ecole.id,
                          child: Text(ecole.nom),
                        ))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedEcoleId = value);
                  }
                },
                decoration: const InputDecoration(
                  labelText: 'Sélectionner une école',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.school_rounded),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _montantController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Montant',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _libelleController,
              decoration: const InputDecoration(
                labelText: 'Libellé',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _create,
          child: _isLoading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Créer'),
        ),
      ],
    );
  }

  Future<void> _create() async {
    if (_selectedEcoleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une école')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _api.createAdminAutorisation(
        schoolId: _selectedEcoleId!,
        type: _selectedType,
        mois: _selectedType == 'salaire' ? _libelleController.text : null,
        data: _selectedType == 'decaissement'
            ? {
                'montant': _montantController.text,
                'libelle': _libelleController.text,
              }
            : null,
      );

      if (mounted) {
        Navigator.pop(context);
        widget.onCreated();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Autorisation créée')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
