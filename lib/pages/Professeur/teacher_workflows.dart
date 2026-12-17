import 'package:flutter/material.dart';

import '../../api/mobile_api.dart';
import '../dashboard_shell.dart';

const _teacherColor = Color(0xffE16D3A);

class TeacherGradesPage extends StatefulWidget {
  const TeacherGradesPage({super.key});

  @override
  State<TeacherGradesPage> createState() => _TeacherGradesPageState();
}

class _TeacherGradesPageState extends State<TeacherGradesPage> {
  final _api = MobileApi();
  final _searchController = TextEditingController();

  late Future<Map<String, dynamic>> _future;

  String _courseFilter = 'Tous';
  String _classFilter = 'Toutes';
  String _statusFilter = 'Tous';
  final Map<int, Future<List<Map<String, dynamic>>>> _coursePeriods = {};

  @override
  void initState() {
    super.initState();
    _future = _api.teacherGrades();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    _coursePeriods.clear();
    final request = _api.teacherGrades();
    setState(() => _future = request);
    await request;
  }

  List<String> _values(
    List<Map<String, dynamic>> notes,
    String parent,
    String key,
  ) {
    final values = notes
        .map((note) {
          final record = _record(note, parent);

          if (parent == 'cours' && key == 'classe') {
            return _courseClassName(record);
          }

          return dashboardText(record, [key], fallback: '');
        })
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return values;
  }

  List<Map<String, dynamic>> _filterNotes(
    List<Map<String, dynamic>> notes,
  ) {
    final search = _searchController.text.trim().toLowerCase();

    return notes.where((note) {
      final evaluation = _record(note, 'evaluation');
      final course = _record(note, 'cours');
      final student = _record(note, 'eleve');

      final studentName = dashboardText(student, ['nom']);
      final courseName = dashboardText(course, ['nom']);
      final className = _courseClassName(course);
      final evaluationName = dashboardText(evaluation, ['nom']);
      final status = dashboardText(note, ['statut'], fallback: 'brouillon');

      final matchesSearch = search.isEmpty ||
          studentName.toLowerCase().contains(search) ||
          courseName.toLowerCase().contains(search) ||
          evaluationName.toLowerCase().contains(search);

      final matchesCourse =
          _courseFilter == 'Tous' || courseName == _courseFilter;

      final matchesClass =
          _classFilter == 'Toutes' || className == _classFilter;

      final matchesStatus = _statusFilter == 'Tous' ||
          status.toLowerCase() == _statusFilter.toLowerCase();

      return matchesSearch && matchesCourse && matchesClass && matchesStatus;
    }).toList();
  }

  Future<void> _editGrade([Map<String, dynamic>? note]) async {
    final isNew = note == null || _id(note['id']) == null;

    final evaluation = _record(note, 'evaluation');
    final course = _record(note, 'cours');
    final student = _record(note, 'eleve');

    final initial = _GradeInput(
      courseId: _id(course['id']),
      evaluationId: _id(evaluation['id']),
      studentId: _id(student['id']),
      score: note?['cote']?.toString() ?? '',
      maximum: evaluation['bareme']?.toString() ?? '',
      action: 'enregistrer',
    );

    final result = await showDialog<_GradeInput>(
      context: context,
      builder: (_) => _GradeEditorDialog(
        initial: initial,
        isNew: isNew,
        courseName:
            dashboardText(course, ['nom'], fallback: 'Cours non identifié'),
        evaluationName: dashboardText(
          evaluation,
          ['nom', 'libelle'],
          fallback: 'Évaluation non identifiée',
        ),
        studentName:
            dashboardText(student, ['nom'], fallback: 'Élève non identifié'),
      ),
    );

    if (result == null || !mounted) return;

    final courseId = result.courseId;
    final evaluationId = result.evaluationId;
    final studentId = result.studentId;

    if (courseId == null || evaluationId == null || studentId == null) {
      _showMessage(
        'Les identifiants du cours, de l’évaluation ou de l’élève sont invalides.',
      );
      return;
    }

    try {
      await _api.saveTeacherGrades(
        courseId: courseId,
        mode: isNew ? 'noter' : 'modifier',
        action: result.action,
        grades: {
          '$evaluationId': {
            '$studentId': result.score,
          },
        },
      );

      if (!mounted) return;

      _showMessage(
        result.action == 'soumettre'
            ? 'La cotation a été soumise.'
            : 'La cotation a été enregistrée.',
      );

      await _refresh();
    } on MobileApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _courseFilter = 'Tous';
      _classFilter = 'Toutes';
      _statusFilter = 'Tous';
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Map<String, List<Map<String, dynamic>>> _groupNotes(
    List<Map<String, dynamic>> notes,
  ) {
    final groups = <String, List<Map<String, dynamic>>>{};

    for (final note in notes) {
      final course = _record(note, 'cours');

      final className = _courseClassName(course);

      final courseName = dashboardText(
        course,
        ['nom'],
        fallback: 'Cours non défini',
      );

      final key = '$className|||$courseName';

      groups.putIfAbsent(key, () => []);
      groups[key]!.add(note);
    }

    return groups;
  }

  Widget _buildGradeTable(
    String className,
    String courseName,
    List<Map<String, dynamic>> notes,
  ) {
    final courseId = _id(_record(notes.first, 'cours')['id']);
    final periodsFuture = courseId == null
        ? Future.value(<Map<String, dynamic>>[])
        : _coursePeriods.putIfAbsent(
            courseId,
            () async {
              final response = await _api.teacherGradePeriods(courseId);
              return dashboardRecords(
                response,
                ['periodes', 'périodes', 'periods'],
              );
            },
          );

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: periodsFuture,
      builder: (context, snapshot) {
        final allowedPeriods = snapshot.data ?? const [];
        final periodsByKey = <String, Map<String, dynamic>>{};

        for (final period in allowedPeriods) {
          periodsByKey[_periodKey(period)] = period;
        }
        for (final note in notes) {
          final period = _periodForNote(note);
          if (period != null) {
            periodsByKey.putIfAbsent(_periodKey(period), () => period);
          }
        }

        final periods = periodsByKey.values.toList()..sort(_comparePeriods);
        final visiblePeriods = periods;

        final studentsById = <String, Map<String, dynamic>>{};
        final gradesByStudentAndPeriod =
            <String, Map<String, Map<String, dynamic>>>{};
        for (final note in notes) {
          final student = _record(note, 'eleve');
          final studentId = _id(student['id'])?.toString() ??
              dashboardText(student, ['nom'], fallback: 'Élève non identifié');
          studentsById[studentId] = student;

          final period = _periodForNote(note);
          if (period == null) continue;
          gradesByStudentAndPeriod.putIfAbsent(
              studentId, () => {})[_periodKey(period)] = note;
        }

        final studentIds = studentsById.keys.toList()
          ..sort((a, b) => dashboardText(studentsById[a]!, ['nom'])
              .compareTo(dashboardText(studentsById[b]!, ['nom'])));
        final currentPeriod = periods.cast<Map<String, dynamic>?>().firstWhere(
              (period) => period != null && _isCurrentPeriod(period),
              orElse: () => null,
            );

        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xffE8ECF2)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  className,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: Color(0xff172033),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Cours : $courseName',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _teacherColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Période en cours : ${currentPeriod == null ? 'Non définie' : _gradePeriodLabel(currentPeriod)}',
                  style: const TextStyle(
                    color: Color(0xff475467),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'PÉRIODES AUTORISÉES PAR L’ADMINISTRATION',
                  style: TextStyle(
                    color: Color(0xff667085),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .3,
                  ),
                ),
                const SizedBox(height: 7),
                if (snapshot.connectionState != ConnectionState.done &&
                    periods.isEmpty)
                  const LinearProgressIndicator(
                    color: _teacherColor,
                    minHeight: 2,
                  )
                else if (periods.isEmpty)
                  const Text(
                    'Aucune période autorisée.',
                    style: TextStyle(color: Color(0xff667085)),
                  )
                else
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: periods.map((period) {
                      final current = _isCurrentPeriod(period);
                      final open = _isPeriodAllowed(period);
                      final color = current
                          ? _teacherColor
                          : open
                              ? const Color(0xff159A6B)
                              : const Color(0xff667085);
                      final status = current
                          ? 'En cours'
                          : open
                              ? 'Ouverte'
                              : 'Non ouverte';
                      return Chip(
                        label: Text('${_gradePeriodLabel(period)} • $status'),
                        backgroundColor: color.withValues(alpha: .10),
                        labelStyle: TextStyle(
                          color: color,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide.none,
                        visualDensity: VisualDensity.compact,
                      );
                    }).toList(),
                  ),
                if (snapshot.hasError) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Impossible de charger les périodes autorisées : ${snapshot.error}',
                    style: const TextStyle(
                      color: Color(0xffB42318),
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                if (visiblePeriods.isEmpty)
                  const _EmptyWorkflow(
                    'Aucune période autorisée ne contient de cotation.',
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor:
                          WidgetStateProperty.all(const Color(0xffF5F7FB)),
                      headingTextStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Color(0xff172033),
                      ),
                      columns: [
                        const DataColumn(label: Text('Noms')),
                        ...visiblePeriods.map((period) {
                          final maximum = _maximumForPeriod(notes, period);

                          return DataColumn(
                            numeric: true,
                            label: Text(
                              '${_gradePeriodLabel(period)}\nMax : ${maximum ?? '—'}',
                              textAlign: TextAlign.center,
                            ),
                          );
                        }),
                      ],
                      rows: [
                        for (var index = 0; index < studentIds.length; index++)
                          DataRow(
                            cells: [
                              DataCell(
                                SizedBox(
                                  width: 220,
                                  child: Text(
                                    '${index + 1}. ${dashboardText(
                                      studentsById[studentIds[index]]!,
                                      ['nom'],
                                      fallback: 'Élève non identifié',
                                    )}',
                                  ),
                                ),
                              ),
                              ...visiblePeriods.map((period) {
                                final student =
                                    studentsById[studentIds[index]]!;
                                final studentId = studentIds[index];
                                final periodKey = _periodKey(period);

                                final note = gradesByStudentAndPeriod[studentId]
                                    ?[periodKey];

                                final maximum =
                                    _maximumForPeriod(notes, period);

                                // L'action est liée à CETTE période et à CET élève.
                                final editable = _isPeriodAllowed(period);

                                return DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        note == null
                                            ? '—'
                                            : dashboardText(note, ['cote']),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: _teacherColor,
                                        ),
                                      ),
                                      if (editable)
                                        IconButton(
                                          tooltip: note == null
                                              ? 'Ajouter une cote'
                                              : 'Modifier cette cote',
                                          visualDensity: VisualDensity.compact,
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 34,
                                            minHeight: 34,
                                          ),
                                          onPressed: () {
                                            final gradeToEdit = note ??
                                                {
                                                  'eleve': student,
                                                  'cours': _record(
                                                      notes.first, 'cours'),
                                                  'evaluation': period,
                                                  'cote': '',
                                                };

                                            _editGrade(gradeToEdit);
                                          },
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 18,
                                            color: _teacherColor,
                                          ),
                                        ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 5),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${studentsById.length} élève(s)',
                    style: const TextStyle(
                      color: Color(0xff667085),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Map<String, dynamic>? _periodForNote(Map<String, dynamic> note) {
    // Dans la réponse API actuelle, l'évaluation représente
    // directement la période : Période 1, Période 2, etc.
    final evaluation = _record(note, 'evaluation');

    final evaluationId = _id(evaluation['id']);
    if (evaluationId == null) return null;

    return {
      ...evaluation,
      'id': evaluationId,
      'libelle':
          evaluation['nom'] ?? evaluation['libelle'] ?? 'Période $evaluationId',
      'bareme': evaluation['bareme'],
    };
  }

  String _periodKey(Map<String, dynamic> period) {
    final id = _id(
      period['id'] ??
          period['evaluationId'] ??
          period['evaluation_id'] ??
          period['periodeId'] ??
          period['periode_id'],
    );

    return id != null
        ? 'id:$id'
        : 'label:${_gradePeriodLabel(period).toLowerCase()}';
  }

  String _gradePeriodLabel(Map<String, dynamic> period) => dashboardText(
        period,
        ['libelle', 'nom', 'titre', 'designation', 'numero', 'periode'],
        fallback: 'Période ${period['id'] ?? ''}',
      );

  int _comparePeriods(
    Map<String, dynamic> first,
    Map<String, dynamic> second,
  ) {
    final firstNumber = _id(first['numero'] ?? first['ordre']);
    final secondNumber = _id(second['numero'] ?? second['ordre']);
    if (firstNumber != null && secondNumber != null) {
      return firstNumber.compareTo(secondNumber);
    }
    return _gradePeriodLabel(first).compareTo(_gradePeriodLabel(second));
  }

  int? _periodFlag(Map<String, dynamic> period, List<String> keys) {
    for (final key in keys) {
      final value = period[key];
      if (value is bool) return value ? 1 : 0;
      if (value is num) return value == 0 ? 0 : 1;
      if (value != null) {
        final normalized = value
            .toString()
            .trim()
            .toLowerCase()
            .replaceAll('_', ' ')
            .replaceAll('-', ' ')
            .replaceAll('é', 'e')
            .replaceAll('è', 'e');
        if (['true', '1', 'oui', 'yes', 'ouvert', 'ouverte', 'actif'].contains(
          normalized,
        )) {
          return 1;
        }
        if ([
          'false',
          '0',
          'non',
          'no',
          'ferme',
          'fermee',
          'non ouverte',
          'non ouvert',
          'inactif',
        ].contains(normalized)) {
          return 0;
        }
      }
    }
    return null;
  }

  bool _isCurrentPeriod(Map<String, dynamic> period) {
    final current = _periodFlag(period, [
      'enCours',
      'en_cours',
      'courante',
      'estEnCours',
      'isCurrent',
      'is_current',
      'current',
    ]);
    final status = _normalizedPeriodStatus(period);
    return current == 1 ||
        status.contains('en cours') ||
        status.contains('current');
  }

  bool _isPeriodAllowed(Map<String, dynamic> period) {
    final allowed = _periodFlag(period, [
      'autorisee',
      'autorisée',
      'autorise',
      'authorized',
      'isAuthorized',
      'is_authorized',
      'ouverte',
      'ouvert',
      'isOpen',
      'is_open',
      'open',
    ]);

    if (allowed != null) return allowed == 1;

    final status = _normalizedPeriodStatus(period);

    if (status.contains('ferme') ||
        status.contains('closed') ||
        status.contains('non ouvert')) {
      return false;
    }

    // Sans information explicite de l'administration,
    // on ne permet pas la modification.
    return false;
  }

  String _normalizedPeriodStatus(Map<String, dynamic> period) =>
      dashboardText(period, ['statut', 'status'], fallback: '')
          .toLowerCase()
          .replaceAll('_', ' ')
          .replaceAll('-', ' ')
          .replaceAll('é', 'e')
          .replaceAll('è', 'e');

  String? _maximumForPeriod(
    List<Map<String, dynamic>> notes,
    Map<String, dynamic> period,
  ) {
    for (final note in notes) {
      final notePeriod = _periodForNote(note);
      if (notePeriod != null && _periodKey(notePeriod) == _periodKey(period)) {
        final maximum = _record(note, 'evaluation')['bareme'];
        if (maximum != null) return maximum.toString();
      }
    }
    final maximum = period['bareme'] ?? period['maximum'] ?? period['max'];
    return maximum?.toString();
  }

  Widget _buildFilters(List<Map<String, dynamic>> notes) {
    final courses = _values(notes, 'cours', 'nom');
    final classes = _values(notes, 'cours', 'classe');

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xffE8ECF2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.filter_alt_outlined, color: _teacherColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Filtrer les cotations',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: _resetFilters,
                  child: const Text('Réinitialiser'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Rechercher un élève, cours ou évaluation',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: const Color(0xffF5F7FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue:
                  courses.contains(_courseFilter) ? _courseFilter : 'Tous',
              decoration: const InputDecoration(
                labelText: 'Cours',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: 'Tous',
                  child: Text('Tous les cours'),
                ),
                ...courses.map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(value, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _courseFilter = value ?? 'Tous');
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue:
                  classes.contains(_classFilter) ? _classFilter : 'Toutes',
              decoration: const InputDecoration(
                labelText: 'Classe',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: 'Toutes',
                  child: Text('Toutes les classes'),
                ),
                ...classes.map(
                  (value) => DropdownMenuItem(
                    value: value,
                    child: Text(value),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _classFilter = value ?? 'Toutes');
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _statusFilter,
              decoration: const InputDecoration(
                labelText: 'Statut',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                    value: 'Tous', child: Text('Tous les statuts')),
                DropdownMenuItem(value: 'brouillon', child: Text('Brouillon')),
                DropdownMenuItem(value: 'soumise', child: Text('Soumise')),
                DropdownMenuItem(value: 'validee', child: Text('Validée')),
              ],
              onChanged: (value) {
                setState(() => _statusFilter = value ?? 'Tous');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffF5F7FB),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final result = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => const TeacherGradeEntryPage(),
              ),
            );

            if (!mounted) return;

            if (result == true) {
              await _refresh();
            }
          },
          backgroundColor: _teacherColor,
          foregroundColor: Colors.white,
          elevation: 3,
          icon: const Icon(Icons.add_rounded),
          label: const Text(
            'Saisir les cotations',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(
                  color: _teacherColor,
                ),
              );
            }

            if (snapshot.hasError) {
              return DashboardError(
                message: snapshot.error.toString(),
                retry: () {
                  setState(() {
                    _future = _api.teacherGrades();
                  });
                },
              );
            }

            final notes = dashboardRecords(
              snapshot.data!,
              ['cotations'],
            );

            final filteredNotes = _filterNotes(notes);
            final groupedNotes = _groupNotes(filteredNotes);

            return RefreshIndicator(
              onRefresh: _refresh,
              color: _teacherColor,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                children: [
                  const _WorkflowIntro(
                    icon: Icons.fact_check_rounded,
                    color: _teacherColor,
                    title: 'Saisie et suivi des cotations',
                    subtitle:
                        'Consultez les résultats par classe, cours et évaluation. '
                        'Recherchez une note et filtrez les cotations.',
                  ),
                  const SizedBox(height: 16),

                  // Filtres
                  _buildFilters(notes),

                  const SizedBox(height: 16),

                  // Statistiques
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xffE8ECF2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.analytics_outlined,
                          color: _teacherColor,
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${groupedNotes.length} groupe(s) • '
                            '${filteredNotes.length} cotation(s) trouvée(s) '
                            'sur ${notes.length}',
                            style: const TextStyle(
                              color: Color(0xff475467),
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Résultats
                  if (groupedNotes.isEmpty)
                    const _EmptyWorkflow(
                      'Aucune cotation ne correspond aux filtres sélectionnés.',
                    )
                  else
                    ...groupedNotes.entries.map((entry) {
                      final parts = entry.key.split('|||');

                      return _buildGradeTable(
                        parts[0],
                        parts[1],
                        entry.value,
                      );
                    }),
                ],
              ),
            );
          },
        ),
      );
} // Fin de _TeacherGradesPageState

class _GradeInput {
  const _GradeInput({
    required this.courseId,
    required this.evaluationId,
    required this.studentId,
    required this.score,
    required this.maximum,
    required this.action,
  });

  final int? courseId;
  final int? evaluationId;
  final int? studentId;
  final String score;
  final String maximum;
  final String action;
}

class _GradeEditorDialog extends StatefulWidget {
  const _GradeEditorDialog({
    required this.initial,
    required this.isNew,
    required this.courseName,
    required this.evaluationName,
    required this.studentName,
  });

  final _GradeInput initial;
  final bool isNew;

  final String courseName;
  final String evaluationName;
  final String studentName;

  @override
  State<_GradeEditorDialog> createState() => _GradeEditorDialogState();
}

class _GradeEditorDialogState extends State<_GradeEditorDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _courseId;
  late final TextEditingController _evaluationId;
  late final TextEditingController _studentId;
  late final TextEditingController _score;
  late final TextEditingController _maximum;

  late String _action;

  @override
  void initState() {
    super.initState();

    // Les IDs sont conservés en interne pour l'API.
    _courseId = TextEditingController(
      text: widget.initial.courseId?.toString() ?? '',
    );

    _evaluationId = TextEditingController(
      text: widget.initial.evaluationId?.toString() ?? '',
    );

    _studentId = TextEditingController(
      text: widget.initial.studentId?.toString() ?? '',
    );

    _score = TextEditingController(
      text: widget.initial.score,
    );

    _maximum = TextEditingController(
      text: widget.initial.maximum,
    );

    _action = widget.initial.action;
  }

  @override
  void dispose() {
    _courseId.dispose();
    _evaluationId.dispose();
    _studentId.dispose();
    _score.dispose();
    _maximum.dispose();

    super.dispose();
  }

  String? _validateScore(String? value) {
    final score = double.tryParse(
      (value ?? '').trim().replaceAll(',', '.'),
    );

    if (score == null) {
      return 'Saisissez une cote valide.';
    }

    if (score < 0) {
      return 'La cote ne peut pas être négative.';
    }

    final maximum = double.tryParse(
      _maximum.text.trim().replaceAll(',', '.'),
    );

    if (maximum != null && score > maximum) {
      return 'La cote ne peut pas dépasser le barème.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.isNew ? 'Nouvelle cotation' : 'Modifier la cote',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: widget.courseName,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Cours',
                  prefixIcon: Icon(Icons.menu_book_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: widget.evaluationName,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Évaluation',
                  prefixIcon: Icon(Icons.assignment_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                initialValue: widget.studentName,
                readOnly: true,
                decoration: const InputDecoration(
                  labelText: 'Élève',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _score,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText:
                      'Cote (sur ${_maximum.text.isEmpty ? '…' : _maximum.text})',
                  prefixIcon: const Icon(Icons.grade_outlined),
                ),
                validator: _validateScore,
              ),
              if (widget.isNew) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _maximum,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Barème maximum (facultatif)',
                    prefixIcon: Icon(Icons.numbers_outlined),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return null;
                    }

                    return int.tryParse(value!.trim()) == null
                        ? 'Saisissez un nombre entier.'
                        : null;
                  },
                  onChanged: (_) => setState(() {}),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _action,
                decoration: const InputDecoration(
                  labelText: 'Action',
                  prefixIcon: Icon(Icons.send_outlined),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'enregistrer',
                    child: Text('Enregistrer en brouillon'),
                  ),
                  DropdownMenuItem(
                    value: 'soumettre',
                    child: Text('Enregistrer et soumettre'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _action = value);
                  }
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton.icon(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;

            Navigator.pop(
              context,
              _GradeInput(
                courseId: int.parse(_courseId.text),
                evaluationId: int.parse(_evaluationId.text),
                studentId: int.parse(_studentId.text),
                score: _score.text.trim(),
                maximum: _maximum.text.trim(),
                action: _action,
              ),
            );
          },
          icon: const Icon(Icons.save_outlined),
          label: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

class _GradeEditorDialogState extends State<_GradeEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _courseId;
  late final TextEditingController _evaluationId;
  late final TextEditingController _studentId;
  late final TextEditingController _score;
  late final TextEditingController _maximum;
  late String _action;

  @override
  void initState() {
    super.initState();
    _courseId = TextEditingController(
      text: widget.initial.courseId?.toString() ?? '',
    );
    _evaluationId = TextEditingController(
      text: widget.initial.evaluationId?.toString() ?? '',
    );
    _studentId = TextEditingController(
      text: widget.initial.studentId?.toString() ?? '',
    );
    _score = TextEditingController(text: widget.initial.score);
    _maximum = TextEditingController(text: widget.initial.maximum);
    _action = widget.initial.action;
  }

  @override
  void dispose() {
    _courseId.dispose();
    _evaluationId.dispose();
    _studentId.dispose();
    _score.dispose();
    _maximum.dispose();
    super.dispose();
  }

  String? _validateScore(String? value) {
    final score = int.tryParse(value?.trim() ?? '');
    final maximum = int.tryParse(_maximum.text.trim());
    if (score == null || score < 0) return 'Saisissez une cote entière.';
    if (maximum != null && score > maximum) {
      return 'La cote ne peut pas dépasser $maximum.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(
          widget.isNew ? 'Nouvelle cotation' : 'Modifier la cote',
        ),
        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: widget.courseName,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Cours',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: widget.evaluationName,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Évaluation',
                    prefixIcon: Icon(Icons.assignment_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: widget.studentName,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: 'Élève',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _score,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText:
                        'Cote (sur ${_maximum.text.isEmpty ? '…' : _maximum.text})',
                    prefixIcon: const Icon(Icons.grade_outlined),
                  ),
                  validator: _validateScore,
                ),
                if (widget.isNew) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _maximum,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Barème maximum (facultatif)',
                      prefixIcon: Icon(Icons.numbers_outlined),
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) return null;

                      return int.tryParse(value!.trim()) == null
                          ? 'Saisissez un nombre entier.'
                          : null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _action,
                  decoration: const InputDecoration(
                    labelText: 'Action',
                    prefixIcon: Icon(Icons.send_outlined),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'enregistrer',
                      child: Text('Enregistrer en brouillon'),
                    ),
                    DropdownMenuItem(
                      value: 'soumettre',
                      child: Text('Enregistrer et soumettre'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _action = value);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton.icon(
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;

              Navigator.pop(
                context,
                _GradeInput(
                  courseId: int.parse(_courseId.text),
                  evaluationId: int.parse(_evaluationId.text),
                  studentId: int.parse(_studentId.text),
                  score: _score.text.trim(),
                  maximum: _maximum.text.trim(),
                  action: _action,
                ),
              );
            },
            icon: const Icon(Icons.save_outlined),
            label: const Text('Enregistrer'),
          ),
        ],
      );
}

class _IdField extends StatelessWidget {
  const _IdField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label),
        validator: (value) {
          final id = int.tryParse(value?.trim() ?? '');
          return id == null || id < 1
              ? 'Saisissez un identifiant valide.'
              : null;
        },
      );
}

class TeacherPreparationsPage extends StatefulWidget {
  const TeacherPreparationsPage({super.key});

  @override
  State<TeacherPreparationsPage> createState() =>
      _TeacherPreparationsPageState();
}

class _TeacherPreparationsPageState extends State<TeacherPreparationsPage> {
  final _api = MobileApi();
  late Future<Map<String, dynamic>> _future;
  final _searchController = TextEditingController();

  String _courseFilter = 'Tous';
  String _statusFilter = 'Tous';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _preparationCourses(
    List<Map<String, dynamic>> preparations,
  ) {
    final values = preparations
        .map((item) =>
            dashboardText(_record(item, 'cours'), ['nom'], fallback: ''))
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    return values;
  }

  List<Map<String, dynamic>> _filterPreparations(
    List<Map<String, dynamic>> preparations,
  ) {
    final search = _searchController.text.trim().toLowerCase();

    return preparations.where((preparation) {
      final course = _record(preparation, 'cours');

      final subject = dashboardText(preparation, ['sujet']);
      final courseName = dashboardText(course, ['nom']);
      final className = dashboardText(course, ['classe']);
      final status = dashboardText(
        preparation,
        ['statut'],
        fallback: 'brouillon',
      );

      final matchesSearch = search.isEmpty ||
          subject.toLowerCase().contains(search) ||
          courseName.toLowerCase().contains(search) ||
          className.toLowerCase().contains(search);

      final matchesCourse =
          _courseFilter == 'Tous' || courseName == _courseFilter;

      final matchesStatus = _statusFilter == 'Tous' ||
          status.toLowerCase() == _statusFilter.toLowerCase();

      return matchesSearch && matchesCourse && matchesStatus;
    }).toList();
  }

  Widget _buildPreparationFilters(
    List<Map<String, dynamic>> preparations,
  ) {
    final courses = _preparationCourses(preparations);

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xffE8ECF2)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.filter_alt_outlined, color: _teacherColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Filtrer les préparations',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      _courseFilter = 'Tous';
                      _statusFilter = 'Tous';
                    });
                  },
                  child: const Text('Réinitialiser'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Rechercher un sujet ou un cours',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                filled: true,
                fillColor: const Color(0xffF5F7FB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue:
                  courses.contains(_courseFilter) ? _courseFilter : 'Tous',
              decoration: const InputDecoration(
                labelText: 'Cours',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: [
                const DropdownMenuItem(
                  value: 'Tous',
                  child: Text('Tous les cours'),
                ),
                ...courses.map(
                  (course) => DropdownMenuItem(
                    value: course,
                    child: Text(course, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _courseFilter = value ?? 'Tous');
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _statusFilter,
              decoration: const InputDecoration(
                labelText: 'Statut',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: const [
                DropdownMenuItem(
                    value: 'Tous', child: Text('Tous les statuts')),
                DropdownMenuItem(value: 'brouillon', child: Text('Brouillon')),
                DropdownMenuItem(value: 'soumise', child: Text('Soumise')),
                DropdownMenuItem(value: 'validee', child: Text('Validée')),
                DropdownMenuItem(
                    value: 'a_corriger', child: Text('À corriger')),
              ],
              onChanged: (value) {
                setState(() => _statusFilter = value ?? 'Tous');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _future = _api.teacherPreparations();
  }

  Future<void> _refresh() async {
    final request = _api.teacherPreparations();
    setState(() => _future = request);
    await request;
  }

  Future<void> _editPreparation([Map<String, dynamic>? preparation]) async {
    final course = _record(preparation, 'cours');
    final payload = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _PreparationEditorDialog(
        preparation: preparation,
        courseId: course['id']?.toString() ?? '',
      ),
    );
    if (payload == null || !mounted) return;

    try {
      final id = _id(preparation?['id']);
      if (id == null) {
        await _api.createTeacherPreparation(payload);
      } else {
        await _api.updateTeacherPreparation(id, payload);
      }
      if (!mounted) return;
      _showMessage(
        id == null
            ? 'La préparation a été créée.'
            : 'La préparation a été modifiée.',
      );
      await _refresh();
    } on MobileApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _submitPreparation(Map<String, dynamic> preparation) async {
    final id = _id(preparation['id']);
    if (id == null) {
      _showMessage('Identifiant de préparation invalide.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Soumettre la préparation ?'),
        content: const Text(
          'La direction pourra alors valider la fiche ou demander une correction.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Soumettre'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.submitTeacherPreparation(id);
      if (!mounted) return;
      _showMessage('La préparation a été soumise.');
      await _refresh();
    } on MobileApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffF5F7FB),
        appBar: AppBar(
          title: const Text('Préparations de cours'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff172033),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _editPreparation(),
          backgroundColor: _teacherColor,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Créer une fiche'),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: _teacherColor),
              );
            }
            if (snapshot.hasError) {
              return DashboardError(
                message: snapshot.error.toString(),
                retry: () =>
                    setState(() => _future = _api.teacherPreparations()),
              );
            }

            final preparations = dashboardRecords(
              snapshot.data!,
              ['preparations'],
            );

            final filteredPreparations = _filterPreparations(preparations);
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                children: [
                  const _WorkflowIntro(
                    icon: Icons.menu_book_rounded,
                    color: _teacherColor,
                    title: 'Fiches de préparation',
                    subtitle:
                        'Créez une fiche, complétez-la puis soumettez-la à la direction.',
                  ),
                  const SizedBox(height: 12),
                  _buildPreparationFilters(preparations),
                  const SizedBox(height: 12),
                  if (filteredPreparations.isEmpty)
                    const _EmptyWorkflow(
                      'Aucune préparation. Appuyez sur « Créer une fiche » pour commencer.',
                    )
                  else
                    ...filteredPreparations.map((preparation) {
                      final course = _record(preparation, 'cours');
                      final status = dashboardText(
                        preparation,
                        ['statut'],
                        fallback: 'brouillon',
                      );
                      final editable = [
                        'brouillon',
                        'a_corriger',
                        'à_corriger',
                      ].contains(status.toLowerCase());
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.description_outlined,
                                    color: _teacherColor,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      dashboardText(
                                        preparation,
                                        ['sujet'],
                                        fallback: dashboardText(
                                          course,
                                          ['nom'],
                                          fallback: 'Préparation de cours',
                                        ),
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  _StatusChip(status: status),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${dashboardText(course, [
                                      'nom'
                                    ], fallback: 'Cours')}'
                                ' • ${dashboardText(course, [
                                      'classe'
                                    ], fallback: 'Classe')}'
                                '\n${dashboardText(preparation, ['dateCours'])}'
                                ' • ${dashboardText(preparation, [
                                      'heureDebut'
                                    ], fallback: '')}'
                                '${dashboardText(preparation, [
                                      'heureFin'
                                    ], fallback: '').isEmpty ? '' : ' – ${dashboardText(preparation, [
                                        'heureFin'
                                      ])}'}',
                                style: const TextStyle(
                                  color: Color(0xff667085),
                                  height: 1.45,
                                ),
                              ),
                              if (dashboardText(
                                preparation,
                                ['commentaireDirection'],
                                fallback: '',
                              ).isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Commentaire : ${preparation['commentaireDirection']}',
                                  style: const TextStyle(
                                    color: Color(0xffA64B21),
                                  ),
                                ),
                              ],
                              if (editable) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      onPressed: () =>
                                          _editPreparation(preparation),
                                      icon: const Icon(Icons.edit_outlined),
                                      label: const Text('Modifier'),
                                    ),
                                    const SizedBox(width: 4),
                                    FilledButton.tonalIcon(
                                      onPressed: () =>
                                          _submitPreparation(preparation),
                                      icon: const Icon(Icons.send_rounded),
                                      label: const Text('Soumettre'),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                ],
              ),
            );
          },
        ),
      );
}

class _PreparationField {
  const _PreparationField(
    this.key,
    this.label, {
    this.required = false,
    this.multiline = false,
  });

  final String key;
  final String label;
  final bool required;
  final bool multiline;
}

const _preparationFields = [
  _PreparationField('coursId', 'ID du cours', required: true),
  _PreparationField('dateCours', 'Date du cours (AAAA-MM-JJ)', required: true),
  _PreparationField('jour', 'Jour', required: true),
  _PreparationField('heureDebut', 'Heure de début (HH:MM)'),
  _PreparationField('heureFin', 'Heure de fin (HH:MM)'),
  _PreparationField('sujet', 'Sujet', required: true),
  _PreparationField('reference', 'Référence'),
  _PreparationField('objectifGeneral', 'Objectif général', multiline: true),
  _PreparationField(
    'objectifsSpecifiques',
    'Objectifs spécifiques',
    multiline: true,
  ),
  _PreparationField('matiere', 'Matière'),
  _PreparationField('methode', 'Méthode', multiline: true),
  _PreparationField('materielDidactique', 'Matériel didactique',
      multiline: true),
  _PreparationField(
    'activitesInitialesEnseignant',
    'Activités initiales de l’enseignant',
    multiline: true,
  ),
  _PreparationField(
    'activitesInitialesEleves',
    'Activités initiales des élèves',
    multiline: true,
  ),
  _PreparationField(
    'activitesPrincipalesEnseignant',
    'Activités principales de l’enseignant',
    multiline: true,
  ),
  _PreparationField(
    'activitesPrincipalesEleves',
    'Activités principales des élèves',
    multiline: true,
  ),
  _PreparationField(
    'activitesFinalesEnseignant',
    'Activités finales de l’enseignant',
    multiline: true,
  ),
  _PreparationField(
    'activitesFinalesEleves',
    'Activités finales des élèves',
    multiline: true,
  ),
  _PreparationField('evaluation', 'Évaluation', multiline: true),
  _PreparationField('devoir', 'Devoir', multiline: true),
];

class _PreparationEditorDialog extends StatefulWidget {
  const _PreparationEditorDialog({
    required this.preparation,
    required this.courseId,
  });

  final Map<String, dynamic>? preparation;
  final String courseId;

  @override
  State<_PreparationEditorDialog> createState() =>
      _PreparationEditorDialogState();
}

class _PreparationEditorDialogState extends State<_PreparationEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final field in _preparationFields)
        field.key: TextEditingController(
          text: _initialValue(field.key),
        ),
    };
  }

  String _initialValue(String key) {
    final current = widget.preparation?[key];
    if (current != null) return current.toString();
    if (key == 'coursId') return widget.courseId;
    if (key == 'dateCours') {
      return DateTime.now().toIso8601String().substring(0, 10);
    }
    return '';
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.preparation != null;
    return AlertDialog(
      title:
          Text(isEditing ? 'Modifier la préparation' : 'Nouvelle préparation'),
      content: SizedBox(
        width: 520,
        height: MediaQuery.sizeOf(context).height * .65,
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              const Text(
                'Saisissez l’identifiant du cours puis complétez les champs requis.',
                style: TextStyle(color: Color(0xff667085)),
              ),
              const SizedBox(height: 12),
              ..._preparationFields.map((field) {
                final controller = _controllers[field.key]!;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextFormField(
                    controller: controller,
                    keyboardType: field.key == 'coursId'
                        ? TextInputType.number
                        : TextInputType.text,
                    maxLines: field.multiline ? 3 : 1,
                    decoration: InputDecoration(labelText: field.label),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (field.required && text.isEmpty) {
                        return 'Ce champ est obligatoire.';
                      }
                      if (field.key == 'coursId' &&
                          (int.tryParse(text) == null || int.parse(text) < 1)) {
                        return 'Saisissez un identifiant valide.';
                      }
                      if (field.key == 'dateCours' &&
                          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
                        return 'Utilisez le format AAAA-MM-JJ.';
                      }
                      if (field.key.startsWith('heure') &&
                          text.isNotEmpty &&
                          !RegExp(r'^\d{2}:\d{2}$').hasMatch(text)) {
                        return 'Utilisez le format HH:MM.';
                      }
                      return null;
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final payload = <String, dynamic>{
              for (final field in _preparationFields)
                field.key: _controllers[field.key]!.text.trim(),
            };
            payload['coursId'] = int.parse(payload['coursId'] as String);
            for (final key in ['heureDebut', 'heureFin']) {
              if ((payload[key] as String).isEmpty) payload[key] = null;
            }
            Navigator.pop(context, payload);
          },
          child: Text(isEditing ? 'Enregistrer' : 'Créer'),
        ),
      ],
    );
  }
}

class StudentGradesPage extends StatelessWidget {
  const StudentGradesPage({
    super.key,
    required this.grades,
    this.title = 'Mes notes',
  });

  final List<Map<String, dynamic>> grades;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffF5F7FB),
        appBar: AppBar(
          title: Text(title),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff172033),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (grades.isEmpty)
              const _EmptyWorkflow('Aucune note validée n’est disponible.'),
            ...grades.map((grade) {
              final score = dashboardText(grade, ['cote']);
              final maximum = dashboardText(grade, ['bareme']);
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 5),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xffEEE8FF),
                    foregroundColor: Color(0xff7B4DD8),
                    child: Icon(Icons.grade_rounded),
                  ),
                  title: Text(
                    dashboardText(grade, ['evaluation'],
                        fallback: 'Évaluation'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${dashboardText(grade, ['cours'], fallback: 'Cours')}'
                    '${dashboardText(grade, [
                          'observation'
                        ], fallback: '').isEmpty ? '' : ' • ${dashboardText(grade, [
                            'observation'
                          ])}'}',
                  ),
                  trailing: Text(
                    '$score${maximum == '—' ? '' : '/$maximum'}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      );
}

class _WorkflowIntro extends StatelessWidget {
  const _WorkflowIntro({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: color.withValues(alpha: .12),
              foregroundColor: color,
              child: Icon(icon),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: Color(0xff667085),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = normalized == 'validee'
        ? const Color(0xff159A6B)
        : normalized == 'soumise'
            ? const Color(0xff3498DB)
            : normalized.contains('corriger')
                ? const Color(0xffD99018)
                : const Color(0xff667085);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyWorkflow extends StatelessWidget {
  const _EmptyWorkflow(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xff667085), height: 1.4),
        ),
      );
}

class TeacherGradeEntryPage extends StatefulWidget {
  const TeacherGradeEntryPage({super.key});

  @override
  State<TeacherGradeEntryPage> createState() => _TeacherGradeEntryPageState();
}

class _TeacherGradeEntryPageState extends State<TeacherGradeEntryPage> {
  final _api = MobileApi();

  late Future<Map<String, dynamic>> _future;

  int? _selectedCourseId;
  int? _selectedPeriodId;
  int? _selectedEvaluationId;
  List<Map<String, dynamic>> _periods = [];
  bool _loadingPeriods = false;
  String? _periodError;

  String _action = 'enregistrer';

  final Map<int, TextEditingController> _controllers = {};

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _future = _api.teacherGrades();
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _clearGradeControllers() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }

    _controllers.clear();
  }

  // Future<void> _loadPeriods(int courseId) async {
  //   setState(() {
  //     _loadingPeriods = true;
  //     _periodError = null;
  //   });

  //   try {
  //     final response = await _api.teacherGradePeriods(courseId);
  //     if (!mounted || _selectedCourseId != courseId) return;

  //     setState(() {
  //       _periods = dashboardRecords(
  //         response,
  //         ['periodes', 'périodes', 'periods'],
  //       );
  //       _loadingPeriods = false;
  //     });
  //   } on MobileApiException catch (error) {
  //     if (!mounted || _selectedCourseId != courseId) return;

  //     setState(() {
  //       _periods = [];
  //       _loadingPeriods = false;
  //       _periodError = error.message;
  //     });
  //   }
  // }

  Future<void> _loadPeriods(int courseId) async {
    debugPrint('');
    debugPrint('========== DEBUG CHARGEMENT PÉRIODES ==========');
    debugPrint('ID du cours sélectionné : $courseId');

    setState(() {
      _loadingPeriods = true;
      _periodError = null;
    });

    try {
      debugPrint('Appel API teacherGradePeriods($courseId)...');

      final response = await _api.teacherGradePeriods(courseId);

      debugPrint('Réponse API complète : $response');
      debugPrint('Type de réponse : ${response.runtimeType}');
      debugPrint('Clés reçues : ${response.keys.toList()}');

      final periods = dashboardRecords(
        response,
        ['periodes', 'périodes', 'periods'],
      );

      debugPrint('Nombre de périodes : ${periods.length}');
      debugPrint('Périodes récupérées : $periods');

      if (!mounted) return;

      setState(() {
        _periods = periods;
        _selectedPeriodId = null;
        _selectedEvaluationId = null;
      });
    } catch (e, stackTrace) {
      debugPrint('ERREUR CHARGEMENT PÉRIODES');
      debugPrint('Type : ${e.runtimeType}');
      debugPrint('Message : $e');
      debugPrint('StackTrace : $stackTrace');

      if (!mounted) return;

      setState(() {
        _periodError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingPeriods = false;
        });
      }
      debugPrint('===============================================');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _refresh() async {
    setState(() {
      _future = _api.teacherGrades();
    });

    await _future;
  }

  List<Map<String, dynamic>> _getCourses(
    List<Map<String, dynamic>> notes,
  ) {
    final courses = <int, Map<String, dynamic>>{};

    for (final note in notes) {
      final course = _record(note, 'cours');
      final id = _id(course['id']);

      if (id != null) {
        courses[id] = course;
      }
    }

    return courses.values.toList();
  }

  List<Map<String, dynamic>> _getEvaluations(
    List<Map<String, dynamic>> notes,
  ) {
    final evaluations = <int, Map<String, dynamic>>{};

    for (final note in notes) {
      final course = _record(note, 'cours');
      final evaluation = _record(note, 'evaluation');

      if (_id(course['id']) == _selectedCourseId &&
          _matchesSelectedPeriod(note, evaluation)) {
        final id = _id(evaluation['id']);

        if (id != null) {
          evaluations[id] = evaluation;
        }
      }
    }

    return evaluations.values.toList();
  }

  bool _matchesSelectedPeriod(
    Map<String, dynamic> note,
    Map<String, dynamic> evaluation,
  ) {
    if (_selectedPeriodId == null) return true;

    final selectedPeriod = _periods.firstWhere(
      (period) => _id(period['id']) == _selectedPeriodId,
      orElse: () => const {},
    );
    if (selectedPeriod.isEmpty) return false;

    final evaluationPeriod = _record(evaluation, 'periode');
    final notePeriod = _record(note, 'periode');
    final periodId = _id(
          evaluation['periodeId'] ??
              evaluation['periode_id'] ??
              evaluation['idPeriode'] ??
              evaluation['id_periode'] ??
              evaluationPeriod['id'] ??
              note['periodeId'] ??
              note['periode_id'] ??
              notePeriod['id'],
        ) ??
        _id(evaluation['periode']) ??
        _id(note['periode']);
    if (periodId != null) return periodId == _selectedPeriodId;

    final selectedLabel = _periodLabel(selectedPeriod).toLowerCase();
    final evaluationLabel = dashboardText(
      evaluationPeriod,
      ['libelle', 'nom', 'titre', 'designation'],
      fallback: dashboardText(
        notePeriod,
        ['libelle', 'nom', 'titre', 'designation'],
        fallback: dashboardText(
          evaluation,
          ['periode', 'période'],
          fallback: dashboardText(note, ['periode', 'période'], fallback: ''),
        ),
      ),
    ).toLowerCase();

    return evaluationLabel.isNotEmpty && evaluationLabel == selectedLabel;
  }

  String _periodLabel(Map<String, dynamic> period) => dashboardText(
        period,
        ['libelle', 'nom', 'titre', 'designation', 'numero', 'periode'],
        fallback: 'Période ${period['id'] ?? ''}',
      );

  List<Map<String, dynamic>> _getStudents(
    List<Map<String, dynamic>> notes,
  ) {
    final students = <int, Map<String, dynamic>>{};

    for (final note in notes) {
      final course = _record(note, 'cours');
      final evaluation = _record(note, 'evaluation');

      if (_id(course['id']) == _selectedCourseId &&
          _id(evaluation['id']) == _selectedEvaluationId) {
        final student = _record(note, 'eleve');
        final id = _id(student['id']);

        if (id != null) {
          students[id] = student;

          // Préremplir les cotes déjà enregistrées.
          _controllers.putIfAbsent(
            id,
            () => TextEditingController(
              text: note['cote']?.toString() ?? '',
            ),
          );
        }
      }
    }

    final result = students.values.toList();

    result.sort(
      (a, b) => dashboardText(a, ['nom']).compareTo(dashboardText(b, ['nom'])),
    );

    return result;
  }

  Future<void> _save(
    List<Map<String, dynamic>> students,
    Map<String, dynamic> evaluation,
  ) async {
    if (_selectedCourseId == null || _selectedEvaluationId == null) {
      _showMessage('Veuillez sélectionner un cours et une évaluation.');
      return;
    }

    final maximum = _id(evaluation['bareme']);

    final grades = <String, dynamic>{};

    for (final student in students) {
      final studentId = _id(student['id']);

      if (studentId == null) continue;

      final scoreText = _controllers[studentId]?.text.trim() ?? '';

      // Les champs vides sont ignorés.
      if (scoreText.isEmpty) continue;

      final score = int.tryParse(scoreText);

      if (score == null || score < 0) {
        _showMessage(
          'Une cote saisie est invalide. Vérifiez les valeurs.',
        );
        return;
      }

      if (maximum != null && score > maximum) {
        _showMessage(
          'Une cote dépasse le barème maximum de $maximum.',
        );
        return;
      }

      grades['$studentId'] = scoreText;
    }

    if (grades.isEmpty) {
      _showMessage('Veuillez saisir au moins une cote.');
      return;
    }

    setState(() => _saving = true);

    try {
      await _api.saveTeacherGrades(
        courseId: _selectedCourseId!,
        action: _action,
        mode: 'noter',
        grades: {
          '$_selectedEvaluationId': grades,
        },
      );

      if (!mounted) return;

      _showMessage(
        _action == 'soumettre'
            ? 'Les cotations ont été soumises.'
            : 'Les cotations ont été enregistrées.',
      );

      Navigator.pop(context, true);
    } on MobileApiException catch (error) {
      if (mounted) {
        _showMessage(error.message);
      }
    } catch (error) {
      if (mounted) {
        _showMessage('Une erreur est survenue : $error');
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: _teacherColor),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: Color(0xff172033),
          ),
        ),
      ],
    );
  }

  Widget _selectionCard({
    required String label,
    required Widget child,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: Color(0xff475467),
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }

  Widget _buildStudentRow(
    Map<String, dynamic> student,
    int index,
    int? maximum,
  ) {
    final id = _id(student['id'])!;

    final controller = _controllers.putIfAbsent(
      id,
      () => TextEditingController(),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xffE8ECF2)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: _teacherColor.withValues(alpha: .10),
            foregroundColor: _teacherColor,
            child: Text(
              '${index + 1}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              dashboardText(
                student,
                ['nom'],
                fallback: 'Élève non identifié',
              ),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xff172033),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 85,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              decoration: InputDecoration(
                hintText: '—',
                suffixText: maximum == null ? '' : '/$maximum',
                filled: true,
                fillColor: const Color(0xffF5F7FB),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FB),
      appBar: AppBar(
        title: const Text('Ajouter des cotations'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff172033),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(
                color: _teacherColor,
              ),
            );
          }

          // if (snapshot.hasError) {
          //   return DashboardError(
          //     message: snapshot.error.toString(),
          //     retry: _refresh,
          //   );
          // }
          if (snapshot.hasError) {
            debugPrint('========== ERREUR CHARGEMENT COTATIONS ==========');
            debugPrint('Type : ${snapshot.error.runtimeType}');
            debugPrint('Erreur : ${snapshot.error}');
            debugPrint('StackTrace : ${snapshot.stackTrace}');
            debugPrint('=================================================');

            return DashboardError(
              message: snapshot.error.toString(),
              retry: _refresh,
            );
          }

          final data = snapshot.data!;

          debugPrint('========== REPONSE API TEACHER GRADES ==========');
          debugPrint('Clés reçues : ${data.keys.toList()}');
          debugPrint('Données complètes : $data');

          final rawCourses = data['cours'];

          debugPrint('Type de cours : ${rawCourses.runtimeType}');
          debugPrint('Cours reçus : $rawCourses');
          debugPrint('================================================');

          final notes = dashboardRecords(data, ['cotations']);
          final courses = dashboardRecords(data, ['cours']);

          // Les évaluations sont récupérées à partir des cotations existantes.
          final evaluations = _getEvaluations(notes);

          // Les élèves sont récupérés à partir des cotations de l'évaluation choisie.
          final students = _getStudents(notes);

          debugPrint('Nombre de cotations : ${notes.length}');
          debugPrint('Nombre de cours : ${courses.length}');
          debugPrint('Nombre d’évaluations : ${evaluations.length}');
          debugPrint('Nombre d’élèves : ${students.length}');
          Map<String, dynamic>? selectedEvaluation;

          for (final evaluation in evaluations) {
            if (_id(evaluation['id']) == _selectedEvaluationId) {
              selectedEvaluation = evaluation;
              break;
            }
          }

          final maximum = selectedEvaluation == null
              ? null
              : _id(selectedEvaluation['bareme']);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
            children: [
              const _WorkflowIntro(
                icon: Icons.edit_note_rounded,
                color: _teacherColor,
                title: 'Saisie des cotations',
                subtitle:
                    'Sélectionnez un cours, une période et une évaluation, puis saisissez les cotes des élèves.',
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(
                    color: Color(0xffE8ECF2),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionTitle(
                        'Informations de cotation',
                        Icons.tune_rounded,
                      ),
                      const SizedBox(height: 18),
                      _selectionCard(
                        label: 'Cours',
                        child: DropdownButtonFormField<int>(
                          key: const ValueKey('teacher-grade-course'),
                          initialValue: _selectedCourseId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'Sélectionner un cours',
                          ),
                          items: courses.map((course) {
                            final id = _id(course['id'])!;
                            return DropdownMenuItem(
                              value: id,
                              child: Text(
                                dashboardText(
                                  course,
                                  ['nom'],
                                  fallback: 'Cours $id',
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            _clearGradeControllers();
                            setState(() {
                              _selectedCourseId = value;
                              _selectedPeriodId = null;
                              _selectedEvaluationId = null;
                              _periods = [];
                              _loadingPeriods = false;
                              _periodError = null;
                            });
                            if (value != null) _loadPeriods(value);
                          },
                        ),
                      ),
                      if (_selectedCourseId != null) ...[
                        const SizedBox(height: 16),
                        _selectionCard(
                          label: 'Période',
                          child: _loadingPeriods
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 12),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _teacherColor,
                                    ),
                                  ),
                                )
                              : _periodError != null
                                  ? Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            _periodError!,
                                            style: const TextStyle(
                                              color: Color(0xffB42318),
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => _loadPeriods(
                                            _selectedCourseId!,
                                          ),
                                          child: const Text('Réessayer'),
                                        ),
                                      ],
                                    )
                                  : _periods.isEmpty
                                      ? const Text(
                                          'Aucune période disponible pour ce cours.',
                                          style: TextStyle(
                                            color: Color(0xff667085),
                                          ),
                                        )
                                      : DropdownButtonFormField<int?>(
                                          key: ValueKey(
                                            'teacher-grade-period-$_selectedCourseId',
                                          ),
                                          initialValue: _selectedPeriodId,
                                          isExpanded: true,
                                          decoration: const InputDecoration(
                                            border: OutlineInputBorder(),
                                            hintText: 'Toutes les périodes',
                                          ),
                                          items: [
                                            const DropdownMenuItem<int?>(
                                              value: null,
                                              child:
                                                  Text('Toutes les périodes'),
                                            ),
                                            ..._periods.map((period) {
                                              final id = _id(period['id']);
                                              if (id == null) return null;
                                              return DropdownMenuItem<int?>(
                                                value: id,
                                                child: Text(
                                                  _periodLabel(period),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              );
                                            }).whereType<
                                                DropdownMenuItem<int?>>(),
                                          ],
                                          onChanged: (value) {
                                            _clearGradeControllers();
                                            setState(() {
                                              _selectedPeriodId = value;
                                              _selectedEvaluationId = null;
                                            });
                                          },
                                        ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      _selectionCard(
                        label: 'Évaluation',
                        child: DropdownButtonFormField<int>(
                          key: ValueKey(
                            'teacher-grade-evaluation-$_selectedCourseId-$_selectedPeriodId',
                          ),
                          initialValue: evaluations.any(
                            (evaluation) =>
                                _id(evaluation['id']) == _selectedEvaluationId,
                          )
                              ? _selectedEvaluationId
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            hintText: 'Sélectionner une évaluation',
                          ),
                          items: evaluations.map((evaluation) {
                            final id = _id(evaluation['id'])!;
                            return DropdownMenuItem(
                              value: id,
                              child: Text(
                                dashboardText(
                                  evaluation,
                                  ['nom'],
                                  fallback: 'Évaluation $id',
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedEvaluationId = value;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (_selectedCourseId != null &&
                  _selectedEvaluationId != null) ...[
                Row(
                  children: [
                    Expanded(
                      child: _sectionTitle(
                        'Liste des élèves',
                        Icons.people_alt_outlined,
                      ),
                    ),
                    if (maximum != null)
                      Text(
                        'Barème : /$maximum',
                        style: const TextStyle(
                          color: _teacherColor,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                if (students.isEmpty)
                  const _EmptyWorkflow(
                    'Aucun élève avec une cotation existante pour cette évaluation.',
                  )
                else ...[
                  ...students.asMap().entries.map(
                        (entry) => _buildStudentRow(
                          entry.value,
                          entry.key,
                          maximum,
                        ),
                      ),
                  const SizedBox(height: 16),
                  Card(
                    elevation: 0,
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(
                        color: Color(0xffE8ECF2),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle(
                            'Finalisation',
                            Icons.task_alt_rounded,
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _action,
                            decoration: const InputDecoration(
                              labelText: 'Action',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'enregistrer',
                                child: Text('Enregistrer en brouillon'),
                              ),
                              DropdownMenuItem(
                                value: 'soumettre',
                                child: Text('Soumettre les cotations'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _action = value);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _saving
                                  ? null
                                  : () => _save(
                                        students,
                                        selectedEvaluation!,
                                      ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _teacherColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.save_rounded),
                              label: Text(
                                _saving
                                    ? 'Enregistrement...'
                                    : 'Enregistrer les cotations',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ],
          );
        },
      ),
    );
  }
}

String _courseClassName(Map<String, dynamic> course) {
  final classe = _record(course, 'classe');

  if (classe.isNotEmpty) {
    return dashboardText(
      classe,
      ['nom'],
      fallback: 'Classe non définie',
    );
  }

  return dashboardText(
    course,
    ['classe'],
    fallback: 'Classe non définie',
  );
}

Map<String, dynamic> _record(Map<String, dynamic>? parent, String key) {
  final value = parent?[key];
  return value is Map ? Map<String, dynamic>.from(value) : const {};
}

int? _id(dynamic value) {
  if (value is int) return value;
  return int.tryParse(value?.toString() ?? '');
}
