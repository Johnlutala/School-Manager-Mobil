import 'package:flutter/material.dart';

import '../../api/mobile_api.dart';
import '../../models/admin_models.dart';
import '../../widgets/app_error.dart';
import 'admin_style.dart';

class AdminClasseElevesPage extends StatefulWidget {
  const AdminClasseElevesPage({
    super.key,
    required this.api,
    required this.ecole,
    required this.classe,
  });

  final MobileApi api;
  final AdminSchool ecole;
  final AdminClassRepartition classe;

  @override
  State<AdminClasseElevesPage> createState() => _AdminClasseElevesPageState();
}

class _AdminClasseElevesPageState extends State<AdminClasseElevesPage> {
  static const Color primaryGreen = AdminStyle.primary;

  late Future<List<_Eleve>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  // CHARGEMENT DES ÉLÈVES
  Future<List<_Eleve>> _load() async {
    final response = await widget.api.adminClasseEleves(
      widget.ecole.id,
      widget.classe.id,
    );
    debugPrint('REPONSE API : $response');
    debugPrint('DATA : ${response['data']}');

    dynamic rawItems = response['items'];

    if (rawItems == null && response['data'] is Map) {
      final data = Map<String, dynamic>.from(response['data'] as Map);
      rawItems = data['items'];
    }

    if (rawItems is! List) {
      throw const FormatException(
        'La liste des élèves est invalide.',
      );
    }

    return rawItems.map((item) {
      if (item is! Map) {
        throw const FormatException(
          'Les données d’un élève sont invalides.',
        );
      }

      return _Eleve.fromJson(
        Map<String, dynamic>.from(item),
      );
    }).toList();
  }

  Future<void> _refresh() async {
    final future = _load();

    setState(() {
      _future = future;
    });

    try {
      await future;
    } catch (error) {
      // FutureBuilder displays the error; avoid an unhandled callback error.
      if (!mounted) debugPrint('Actualisation des élèves : $error');
    }
  }

  // ---------------------------------------------------------
  // AFFICHAGE PRINCIPAL
  // ---------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AdminStyle.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: AdminStyle.text,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.classe.nom,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.ecole.nom,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: AdminStyle.muted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: FutureBuilder<List<_Eleve>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: primaryGreen,
              ),
            );
          }

          if (snapshot.hasError) {
            return AppError(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }

          final eleves = snapshot.data ?? [];

          final total = eleves.length;

          final inscriptionComplete = eleves.where((e) {
            return e.inscription.isNotEmpty &&
                e.inscription.every((f) => f.complet);
          }).length;

          final scolaireComplete = eleves.where((e) {
            return e.scolaire.isNotEmpty && e.scolaire.every((f) => f.complet);
          }).length;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(14),
              children: [
                // RÉSUMÉ
                _ResumeCard(
                  total: total,
                  inscriptionComplete: inscriptionComplete,
                  scolaireComplete: scolaireComplete,
                ),

                const SizedBox(height: 20),

                // TITRE DU TABLEAU
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Liste des élèves',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: primaryGreen.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$total élèves',
                        style: const TextStyle(
                          color: primaryGreen,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                if (eleves.isEmpty)
                  const _EmptyEleves()
                else
                  _ElevesTable(eleves: eleves),

                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------
// RÉSUMÉ DE LA CLASSE
// ---------------------------------------------------------

class _ResumeCard extends StatelessWidget {
  const _ResumeCard({
    required this.total,
    required this.inscriptionComplete,
    required this.scolaireComplete,
  });

  final int total;
  final int inscriptionComplete;
  final int scolaireComplete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminStyle.primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Situation de la classe',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$total élèves inscrits',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: _ResumeStat(
                  label: 'Inscriptions payées',
                  value: '$inscriptionComplete/$total',
                ),
              ),
              Expanded(
                child: _ResumeStat(
                  label: 'Scolarités payées',
                  value: '$scolaireComplete/$total',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ResumeStat extends StatelessWidget {
  const _ResumeStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 19,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

// MESSAGE SI AUCUN ÉLÈVE
class _EmptyEleves extends StatelessWidget {
  const _EmptyEleves();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 35),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.people_outline_rounded,
            size: 55,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 12),
          Text(
            'Aucun élève dans cette classe',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// TABLEAU DES ÉLÈVES
// ---------------------------------------------------------

class _ElevesTable extends StatelessWidget {
  const _ElevesTable({required this.eleves});

  final List<_Eleve> eleves;

  static const Color primaryGreen = AdminStyle.primary;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(
            AdminStyle.tint,
          ),
          headingTextStyle: const TextStyle(
            color: primaryGreen,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
          dataTextStyle: const TextStyle(
            color: Colors.black87,
            fontSize: 12,
          ),
          columnSpacing: 20,
          horizontalMargin: 12,
          dividerThickness: 0.5,
          dataRowMinHeight: 65,
          dataRowMaxHeight: 200,
          columns: const [
            DataColumn(label: Text('N°')),
            DataColumn(label: Text('Noms complets')),
            DataColumn(label: Text('Sexe')),
            DataColumn(label: Text('Payement Frais')),
            DataColumn(label: Text('Frais scolaires')),
          ],
          rows: [
            for (int index = 0; index < eleves.length; index++)
              DataRow(
                cells: [
                  DataCell(
                    Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  DataCell(
                    SizedBox(
                      width: 150,
                      child: Text(
                        eleves[index].nomComplet,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    _SexeCell(sexe: eleves[index].sexe),
                  ),
                  DataCell(
                    _FraisTableCell(
                      frais: eleves[index].inscription,
                    ),
                  ),
                  DataCell(
                    _FraisTableCell(
                      frais: eleves[index].scolaire,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// SEXE
class _SexeCell extends StatelessWidget {
  const _SexeCell({required this.sexe});

  final String sexe;

  @override
  Widget build(BuildContext context) {
    return Text(
      sexe,
      style: const TextStyle(
        fontSize: 12,
        color: Colors.black87,
      ),
    );
  }
}

// DÉTAIL DES FRAIS DANS LE TABLEAU
class _FraisTableCell extends StatelessWidget {
  const _FraisTableCell({required this.frais});

  final List<_Frais> frais;

  @override
  Widget build(BuildContext context) {
    if (frais.isEmpty) {
      return const SizedBox(
        width: 155,
        child: Text(
          'Non configuré',
          style: TextStyle(
            color: Colors.grey,
            fontSize: 11,
          ),
        ),
      );
    }

    return SizedBox(
      width: 155,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (int index = 0; index < frais.length; index++) ...[
            _FraisTableItem(fee: frais[index]),
            if (index < frais.length - 1) const Divider(height: 9),
          ],
        ],
      ),
    );
  }
}

class _FraisTableItem extends StatelessWidget {
  const _FraisTableItem({required this.fee});

  final _Frais fee;

  @override
  Widget build(BuildContext context) {
    final color = fee.complet
        ? const Color(0xff16834B)
        : fee.paye > 0
            ? const Color(0xffD18A18)
            : const Color(0xffD04444);

    final status = fee.complet
        ? 'Payé'
        : fee.paye > 0
            ? 'Partiel'
            : 'Non payé';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            fee.annee == null ? fee.libelle : '${fee.libelle} (${fee.annee})',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                fee.complet
                    ? Icons.check_circle
                    : fee.paye > 0
                        ? Icons.timelapse
                        : Icons.cancel,
                size: 14,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                status,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            'Payé : ${_formatAmount(fee.paye)} ${fee.devise}',
            style: const TextStyle(fontSize: 10),
          ),
          if (!fee.complet && fee.total != null)
            Text(
              'Reste : ${_formatAmount(
                fee.reste ?? (fee.total! - fee.paye).clamp(0, double.infinity),
              )} ${fee.devise}',
              style: TextStyle(
                fontSize: 10,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// FORMATAGE DES MONTANTS
// ---------------------------------------------------------

String _formatAmount(double amount) {
  return amount.toStringAsFixed(2);
}

// ---------------------------------------------------------
// MODÈLE ÉLÈVE
// ---------------------------------------------------------

class _Eleve {
  const _Eleve({
    required this.nomComplet,
    required this.sexe,
    required this.inscription,
    required this.scolaire,
  });

  final String nomComplet;
  final String sexe;
  final List<_Frais> inscription;
  final List<_Frais> scolaire;

  factory _Eleve.fromJson(Map<String, dynamic> json) {
    final nom = json['nomComplet'];
    final sexe = json['sexe'];
    final frais = json['frais'];

    if (nom is! String || sexe is! String || frais is! Map) {
      throw const FormatException(
        'Les données d’un élève sont invalides.',
      );
    }

    List<_Frais> parseFrais(String categorie) {
      final items = frais[categorie];

      if (items == null) return [];

      if (items is! List) {
        throw FormatException(
          'La liste des frais "$categorie" est invalide.',
        );
      }

      return items.map((item) {
        if (item is! Map) {
          throw const FormatException(
            'Les données d’un frais sont invalides.',
          );
        }

        return _Frais.fromJson(
          Map<String, dynamic>.from(item),
        );
      }).toList();
    }

    return _Eleve(
      nomComplet: nom,
      sexe: sexe,
      inscription: parseFrais('inscription'),
      scolaire: parseFrais('scolaire'),
    );
  }
}

// ---------------------------------------------------------
// MODÈLE FRAIS
// ---------------------------------------------------------

class _Frais {
  const _Frais({
    required this.libelle,
    required this.annee,
    required this.devise,
    required this.paye,
    required this.reste,
    required this.complet,
    required this.total,
  });

  final String libelle;
  final String? annee;
  final String devise;
  final double paye;
  final double? reste;
  final bool complet;
  final double? total;

  factory _Frais.fromJson(Map<String, dynamic> json) {
    final libelle = json['libelle'];
    final annee = json['anneeScolaire'];
    final devise = json['devise'];
    final paye = json['paye'];
    final reste = json['reste'];
    final complet = json['complet'];
    final montantTotal = json['montantTotal'] ?? json['montant'];

    if (libelle is! String ||
        (annee != null && annee is! String) ||
        devise is! String ||
        paye is! num ||
        (reste != null && reste is! num) ||
        complet is! bool ||
        (montantTotal != null && montantTotal is! num)) {
      throw const FormatException(
        'Les données d’un frais sont invalides.',
      );
    }

    return _Frais(
      libelle: libelle,
      annee: annee as String?,
      devise: devise,
      paye: paye.toDouble(),
      reste: (reste as num?)?.toDouble(),
      complet: complet,
      total: (montantTotal as num?)?.toDouble(),
    );
  }
}
