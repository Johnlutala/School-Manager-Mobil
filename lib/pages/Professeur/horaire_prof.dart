import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart';

class EmploiDuTempsPage extends StatelessWidget {
  final List<Map<String, dynamic>> schedule;
  

  const EmploiDuTempsPage({
    super.key,
    required this.schedule,
  });

  static const Color primary = Color(0xff25324B);
  static const Color background = Color(0xffF5F7FB);
  static const Color blue = Color(0xff356AE6);

  static const List<String> jours = [
    'Lundi',
    'Mardi',
    'Mercredi',
    'Jeudi',
    'Vendredi',
    'Samedi',
  ];

  @override
  Widget build(BuildContext context) {
    final planning = _buildPlanning();

    // Toutes les plages horaires distinctes.
    final heures = <String>{};

    for (final slot in schedule) {
      final debut = _value(slot, ['heureDebut']);
      final fin = _value(slot, ['heureFin']);

      if (debut.isNotEmpty && fin.isNotEmpty) {
        heures.add('$debut - $fin');
      }
    }

    // Classement chronologique des heures.
    final listeHeures = heures.toList()
      ..sort((a, b) {
        final debutA = _minutes(a.split(' - ').first);
        final debutB = _minutes(b.split(' - ').first);

        return debutA.compareTo(debutB);
      });

    debugPrint('SCHEDULE : ${schedule.first}');

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'Ma Charge Horaire',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        foregroundColor: primary,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Télécharger en PDF',
            padding: const EdgeInsets.all(8),
            constraints: const BoxConstraints(
              minWidth: 44,
              minHeight: 44,
            ),
            alignment: Alignment.center,
            onPressed: schedule.isEmpty ? null : _downloadPdf,
            icon: const Icon(
              Icons.picture_as_pdf_rounded,
              color: Color(0xffD32F2F),
              size: 23,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: schedule.isEmpty
          ? _emptySchedule()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildIntroduction(),

                  const SizedBox(height: 20),

                  _buildLegend(),

                  const SizedBox(height: 16),

                  // Tableau hebdomadaire.
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xffE2E7F0),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Table(
                        defaultColumnWidth: const FixedColumnWidth(125),
                        defaultVerticalAlignment:
                            TableCellVerticalAlignment.middle,
                        border: TableBorder.symmetric(
                          inside: const BorderSide(
                            color: Color(0xffE2E7F0),
                            width: 1,
                          ),
                        ),
                        children: [
                          // En-tête.
                          TableRow(
                            decoration: const BoxDecoration(
                              color: primary,
                            ),
                            children: [
                              _header('HEURE'),
                              ...jours.map(_header),
                            ],
                          ),

                          // Lignes horaires.
                          ...listeHeures.map((heure) {
                            return TableRow(
                              children: [
                                _hourCell(heure),
                                ...jours.map((jour) {
                                  final slots = planning[jour]?[heure] ?? [];

                                  if (slots.isEmpty) {
                                    return _emptyCell();
                                  }

                                  return _courseCell(slots);
                                }),
                              ],
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  _buildSummary(listeHeures, planning),
                ],
              ),
            ),
    );
  }

  // --------------------------------------------------
  // GENERATION DU PDF
  // --------------------------------------------------

  Future<void> _downloadPdf() async {
    if (schedule.isEmpty) return;

    // --------------------------------------------------
    // POLICES
    // --------------------------------------------------

    final fontRegular = pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans.ttf'),
    );

    final fontBold = pw.Font.ttf(
      await rootBundle.load('assets/fonts/DejaVuSans-Bold.ttf'),
    );

    // --------------------------------------------------
    // INFORMATIONS DU PROFESSEUR
    // --------------------------------------------------

    final professeurData = schedule.first['professeur'];

    final nomProfesseur = professeurData is Map
        ? professeurData['nom']?.toString() ?? 'Non renseigné'
        : 'Non renseigné';

    // --------------------------------------------------
    // CALCUL DES TOTAUX
    // --------------------------------------------------

    final totalCours = schedule.length;

    final classes = schedule
        .map((slot) => (slot['classe'] ?? '').toString().trim())
        .where((classe) => classe.isNotEmpty)
        .toSet();

    final totalClasses = classes.length;

    // --------------------------------------------------
    // CONSTRUCTION DU PLANNING
    // --------------------------------------------------

    final planning = _buildPlanning();
    final heures = <String>{};

    for (final slot in schedule) {
      final debut = _value(slot, ['heureDebut']);
      final fin = _value(slot, ['heureFin']);

      if (debut.isNotEmpty && fin.isNotEmpty) {
        heures.add('$debut - $fin');
      }
    }

    final listeHeures = heures.toList()
      ..sort((a, b) {
        return _minutes(a.split(' - ').first)
            .compareTo(_minutes(b.split(' - ').first));
      });

    // --------------------------------------------------
    // LIGNES DU TABLEAU
    // --------------------------------------------------

    final rows = <pw.TableRow>[];

    rows.add(
      pw.TableRow(
        decoration: const pw.BoxDecoration(
          color: PdfColor.fromInt(0xff25324B),
        ),
        children: [
          _pdfCell('HEURE', isHeader: true),
          ...jours.map(
            (jour) => _pdfCell(jour.toUpperCase(), isHeader: true),
          ),
        ],
      ),
    );

    for (final heure in listeHeures) {
      rows.add(
        pw.TableRow(
          children: [
            _pdfCell(heure, isHour: true),
            ...jours.map((jour) {
              final slots = planning[jour]?[heure] ?? [];

              if (slots.isEmpty) {
                return _pdfCell('—', isEmpty: true);
              }

              final contenu = slots.map((slot) {
                final cours = slot['cours'] ?? 'Cours';
                final classe = slot['classe'] ?? '';

                return classe.isEmpty ? cours : '$cours\n$classe';
              }).join('\n\n');

              return _pdfCell(contenu);
            }),
          ],
        ),
      );
    }

    // --------------------------------------------------
    // DOCUMENT PDF
    // --------------------------------------------------

    final pdf = pw.Document(
      version: PdfVersion.pdf_1_5,
      theme: pw.ThemeData.withFont(
        base: fontRegular,
        bold: fontBold,
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          // EN-TÊTE
          pw.Center(
            child: pw.Column(
              children: [
                pw.SizedBox(height: 12),
                pw.Text(
                  'CHARGE HORAIRE',
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 17,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor.fromInt(0xff25324B),
                  ),
                ),
                pw.SizedBox(height: 7),
                pw.Text(
                  'Professeur : $nomProfesseur',
                  style: const pw.TextStyle(fontSize: 11),
                ),
                pw.SizedBox(height: 5),
                pw.Text(
                  'Planning hebdomadaire',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 22),

          // TABLEAU HEBDOMADAIRE
          pw.Table(
            border: pw.TableBorder.all(
              color: const PdfColor.fromInt(0xffDCE2EA),
              width: 0.7,
            ),
            columnWidths: {
              0: const pw.FixedColumnWidth(75),
              for (int i = 1; i <= 6; i++) i: const pw.FlexColumnWidth(1),
            },
            children: rows,
          ),

          pw.SizedBox(height: 22),

          // RÉCAPITULATIF
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: const PdfColor.fromInt(0xffF3F6FA),
              border: pw.Border.all(
                color: const PdfColor.fromInt(0xffDCE2EA),
                width: 0.8,
              ),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(height: 12),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Total cours : $totalCours cours',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      'Total classes : $totalClasses classes',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    // --------------------------------------------------
    // EXPORT PDF
    // --------------------------------------------------

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'charge_horaire_professeur.pdf',
    );
  }

  // --------------------------------------------------
  // CELLULES DU TABLEAU PDF
  // --------------------------------------------------

  pw.Widget _pdfCell(
    String value, {
    bool isHeader = false,
    bool isHour = false,
    bool isEmpty = false,
  }) {
    return pw.Container(
      width: double.infinity,
      height: isHeader ? 32 : 48,
      alignment: pw.Alignment.center,
      padding: const pw.EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 6,
      ),
      decoration: pw.BoxDecoration(
        color: isHeader
            ? const PdfColor.fromInt(0xff25324B)
            : isHour
                ? const PdfColor.fromInt(0xffEAF1FF)
                : isEmpty
                    ? const PdfColor.fromInt(0xffF8FAFC)
                    : const PdfColor.fromInt(0xffffffff),
      ),
      child: pw.Text(
        value,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: isHeader
              ? 8
              : isEmpty
                  ? 13
                  : 7,
          fontWeight: isHeader || isHour || isEmpty
              ? pw.FontWeight.bold
              : pw.FontWeight.normal,
          color: isHeader
              ? const PdfColor.fromInt(0xffffffff)
              : isEmpty
                  ? const PdfColor.fromInt(0xffA0A8B5)
                  : const PdfColor.fromInt(0xff25324B),
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CONSTRUCTION DU PLANNING
  // --------------------------------------------------

  Map<String, Map<String, List<Map<String, String>>>> _buildPlanning() {
    final Map<String, Map<String, List<Map<String, String>>>> planning = {};

    for (final slot in schedule) {
      final jour = _normalizeDay(
        _value(slot, ['jour']),
      );

      final debut = _value(slot, ['heureDebut']);
      final fin = _value(slot, ['heureFin']);

      final cours = _value(slot, [
        'cours',
        'matiere',
        'matière',
      ]);

      final classe = _value(slot, ['classe']);

      final statut = _value(slot, ['statut']);

      if (jour.isEmpty || debut.isEmpty || fin.isEmpty) {
        continue;
      }

      final heure = '$debut - $fin';

      planning.putIfAbsent(jour, () => {});
      planning[jour]!.putIfAbsent(heure, () => []);

      planning[jour]![heure]!.add({
        'cours': cours.isEmpty ? 'Cours' : cours,
        'classe': classe,
        'statut': statut,
      });
    }

    return planning;
  }

  // --------------------------------------------------
  // NORMALISATION DES JOURS
  // --------------------------------------------------

  String _normalizeDay(String value) {
    final normalized = value.trim().toLowerCase();

    for (final jour in jours) {
      if (jour.toLowerCase() == normalized) {
        return jour;
      }
    }

    return '';
  }

  // --------------------------------------------------
  // CONVERSION HEURE EN MINUTES
  // --------------------------------------------------

  int _minutes(String value) {
    final parts = value.split(':');

    if (parts.length < 2) return 0;

    final heures = int.tryParse(parts[0]) ?? 0;
    final minutes = int.tryParse(parts[1]) ?? 0;

    return heures * 60 + minutes;
  }

  // --------------------------------------------------
  // LECTURE DES DONNEES API
  // --------------------------------------------------

  static String _value(
    Map<String, dynamic> data,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = data[key];

      if (value == null) continue;

      if (value is Map) {
        final nom = value['nom'] ?? value['libelle'] ?? value['name'];

        if (nom != null && nom.toString().trim().isNotEmpty) {
          return nom.toString();
        }

        continue;
      }

      final result = value.toString().trim();

      if (result.isNotEmpty) {
        return result;
      }
    }

    return '';
  }

  // --------------------------------------------------
  // INTRODUCTION
  // --------------------------------------------------

  Widget _buildIntroduction() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: primary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.calendar_month_rounded,
                color: Colors.white,
                size: 25,
              ),
              SizedBox(width: 10),
              Text(
                'Planning hebdomadaire',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            'Retrouvez vos cours, vos classes et vos horaires '
            'de prestation.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // LEGENDE
  // --------------------------------------------------

  Widget _buildLegend() {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: blue,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 7),
        const Text(
          'Cours programmé',
          style: TextStyle(
            fontSize: 11,
            color: Colors.blueGrey,
          ),
        ),
        const SizedBox(width: 18),
        const Icon(
          Icons.remove_circle_outline,
          size: 13,
          color: Colors.grey,
        ),
        const SizedBox(width: 5),
        const Text(
          'Libre',
          style: TextStyle(
            fontSize: 11,
            color: Colors.blueGrey,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // EN-TETE DU TABLEAU
  // --------------------------------------------------

  Widget _header(String title) {
    return Container(
      height: 48,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(6),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // CELLULE HEURE
  // --------------------------------------------------

  Widget _hourCell(String heure) {
    return Container(
      constraints: const BoxConstraints(minHeight: 95),
      padding: const EdgeInsets.all(8),
      color: const Color(0xffEAF1FF),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.access_time_rounded,
            color: blue,
            size: 17,
          ),
          const SizedBox(height: 6),
          Text(
            heure,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------
  // CELLULE COURS
  // --------------------------------------------------

  Widget _courseCell(List<Map<String, String>> slots) {
    return Container(
      constraints: const BoxConstraints(minHeight: 95),
      padding: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 7,
      ),
      color: const Color(0xffF1F5FF),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: slots.map((slot) {
          final cours = slot['cours'] ?? 'Cours';
          final classe = slot['classe'] ?? '';
          final statut = slot['statut'] ?? '';

          return Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 2),
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xffDCE6FA),
              ),
            ),
            child: Column(
              children: [
                Text(
                  cours,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: primary,
                  ),
                ),
                if (classe.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    classe,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: blue,
                    ),
                  ),
                ],
                if (statut.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    statut,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 8,
                      color: Colors.blueGrey,
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // --------------------------------------------------
  // CELLULE VIDE
  // --------------------------------------------------

  Widget _emptyCell() {
    return Container(
      constraints: const BoxConstraints(minHeight: 95),
      alignment: Alignment.center,
      color: const Color(0xffFAFBFD),
      child: const Text(
        '—',
        style: TextStyle(
          color: Colors.black26,
          fontSize: 16,
        ),
      ),
    );
  }

  // --------------------------------------------------
  // RESUME
  // --------------------------------------------------

  Widget _buildSummary(
    List<String> heures,
    Map<String, Map<String, List<Map<String, String>>>> planning,
  ) {
    int totalCours = 0;
    final classes = <String>{};

    for (final jour in planning.values) {
      for (final slots in jour.values) {
        totalCours += slots.length;

        for (final slot in slots) {
          final classe = slot['classe'] ?? '';

          if (classe.isNotEmpty) {
            classes.add(classe);
          }
        }
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xffE2E7F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Résumé de la semaine',
            style: TextStyle(
              color: primary,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _summaryItem(
                  Icons.menu_book_rounded,
                  '$totalCours',
                  'Cours programmés',
                ),
              ),
              Expanded(
                child: _summaryItem(
                  Icons.groups_rounded,
                  '${classes.length}',
                  'Classes',
                ),
              ),
              Expanded(
                child: _summaryItem(
                  Icons.schedule_rounded,
                  '${heures.length}',
                  'Heures de cours',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryItem(
    IconData icon,
    String value,
    String label,
  ) {
    return Column(
      children: [
        Icon(
          icon,
          color: blue,
          size: 21,
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 19,
            color: primary,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.blueGrey,
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------
  // AUCUN EMPLOI DU TEMPS
  // --------------------------------------------------

  Widget _emptySchedule() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_month_outlined,
              size: 55,
              color: Colors.black26,
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun créneau horaire disponible',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: primary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Votre emploi du temps apparaîtra ici '
              'dès que des cours seront programmés.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: Colors.blueGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
