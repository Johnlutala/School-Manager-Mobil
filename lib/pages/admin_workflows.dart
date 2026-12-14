import 'dart:convert';

import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import 'Admin/admin_style.dart';
import 'dashboard_shell.dart';

const _adminColor = AdminStyle.primary;

class AdminNotesPage extends StatefulWidget {
  const AdminNotesPage({super.key});

  @override
  State<AdminNotesPage> createState() => _AdminNotesPageState();
}

class _AdminNotesPageState extends State<AdminNotesPage> {
  final _api = MobileApi();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.adminSubmittedNotes();
  }

  Future<void> _refresh() async {
    final request = _api.adminSubmittedNotes();
    setState(() => _future = request);
    await request;
  }

  Future<void> _review(
    int evaluationId,
    String action,
    int count,
  ) async {
    final decision = action == 'valider' ? 'valider' : 'retourner';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(decision == 'valider' ? 'Valider les cotations ?' : 'Retourner les cotations ?'),
        content: Text(
          decision == 'valider'
              ? '$count note(s) de cette évaluation seront validées.'
              : '$count note(s) seront renvoyées au professeur en brouillon.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(decision == 'valider' ? 'Valider' : 'Retourner'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.reviewAdminNotes(
        evaluationId: evaluationId,
        action: decision,
      );
      if (!mounted) return;
      _showMessage(
        decision == 'valider'
            ? 'Les cotations ont été validées.'
            : 'Les cotations ont été retournées.',
      );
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
          title: const Text('Cotations à valider'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff172033),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: _adminColor),
              );
            }
            if (snapshot.hasError) {
              return DashboardError(
                message: snapshot.error.toString(),
                retry: () => setState(() => _future = _api.adminSubmittedNotes()),
              );
            }

            final notes = dashboardRecords(
              snapshot.data!,
              ['notesSoumises'],
            );
            final groups = <String, List<Map<String, dynamic>>>{};
            for (final note in notes) {
              final evaluation = _record(note, 'evaluation');
              final id = evaluation['id']?.toString() ?? '';
              if (id.isNotEmpty) groups.putIfAbsent(id, () => []).add(note);
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _AdminIntro(
                    icon: Icons.fact_check_rounded,
                    title: 'Validation des cotations',
                    subtitle:
                        'Une décision s’applique à toutes les notes soumises pour la même évaluation.',
                  ),
                  const SizedBox(height: 12),
                  if (groups.isEmpty)
                    const _EmptyAdmin('Aucune cotation ne nécessite une validation.'),
                  ...groups.entries.map((entry) {
                    final group = entry.value;
                    final first = group.first;
                    final evaluation = _record(first, 'evaluation');
                    final course = _record(first, 'cours');
                    final evaluationId = int.tryParse(entry.key);
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dashboardText(evaluation, ['nom'], fallback: 'Évaluation'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '${dashboardText(course, ['nom'], fallback: 'Cours')}'
                              ' • ${dashboardText(course, ['classe'], fallback: 'Classe')}'
                              ' • ${group.length} note(s)',
                              style: const TextStyle(color: Color(0xff667085)),
                            ),
                            const Divider(height: 22),
                            ...group.map((note) {
                              final student = _record(note, 'eleve');
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline_rounded,
                                      size: 19,
                                      color: _adminColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        dashboardText(student, ['nom'], fallback: 'Élève'),
                                      ),
                                    ),
                                    Text(
                                      '${dashboardText(note, ['cote'])}/${dashboardText(evaluation, ['bareme'])}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: evaluationId == null
                                        ? null
                                        : () => _review(
                                              evaluationId,
                                              'retourner',
                                              group.length,
                                            ),
                                    child: const Text('Retourner'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: evaluationId == null
                                        ? null
                                        : () => _review(
                                              evaluationId,
                                              'valider',
                                              group.length,
                                            ),
                                    child: const Text('Valider'),
                                  ),
                                ),
                              ],
                            ),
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

class AdminPreparationsPage extends StatefulWidget {
  const AdminPreparationsPage({super.key});

  @override
  State<AdminPreparationsPage> createState() => _AdminPreparationsPageState();
}

class _AdminPreparationsPageState extends State<AdminPreparationsPage> {
  final _api = MobileApi();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.adminPreparations();
  }

  Future<void> _refresh() async {
    final request = _api.adminPreparations();
    setState(() => _future = request);
    await request;
  }

  Future<void> _review(
    Map<String, dynamic> preparation,
    String decision,
  ) async {
    final id = int.tryParse(preparation['id']?.toString() ?? '');
    if (id == null) {
      _showMessage('Identifiant de préparation invalide.');
      return;
    }

    String comment = '';
    if (decision == 'corriger') {
      final result = await showDialog<String>(
        context: context,
        builder: (context) => const _CorrectionCommentDialog(),
      );
      if (result == null || !mounted) return;
      comment = result;
    } else {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Valider la préparation ?'),
          content: const Text('Cette fiche sera marquée comme validée.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Valider'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    try {
      await _api.reviewAdminPreparation(
        preparationId: id,
        decision: decision,
        commentaire: comment,
      );
      if (!mounted) return;
      _showMessage(
        decision == 'valider'
            ? 'La préparation a été validée.'
            : 'La demande de correction a été envoyée.',
      );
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
          title: const Text('Préparations à valider'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff172033),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: _adminColor),
              );
            }
            if (snapshot.hasError) {
              return DashboardError(
                message: snapshot.error.toString(),
                retry: () => setState(() => _future = _api.adminPreparations()),
              );
            }
            final preparations = dashboardRecords(
              snapshot.data!,
              ['preparations'],
            );
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  const _AdminIntro(
                    icon: Icons.menu_book_rounded,
                    title: 'Préparations soumises',
                    subtitle:
                        'Validez les fiches ou renvoyez-les au professeur avec un commentaire obligatoire.',
                  ),
                  const SizedBox(height: 12),
                  if (preparations.isEmpty)
                    const _EmptyAdmin('Aucune préparation ne nécessite une validation.'),
                  ...preparations.map((preparation) {
                    final course = _record(preparation, 'cours');
                    final teacher = _record(preparation, 'professeur');
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dashboardText(preparation, ['sujet'], fallback: 'Préparation de cours'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${dashboardText(course, ['nom'], fallback: 'Cours')}'
                              ' • ${dashboardText(course, ['classe'], fallback: 'Classe')}'
                              '\n${dashboardText(teacher, ['nom'], fallback: 'Professeur')}'
                              ' • ${dashboardText(preparation, ['dateCours'])}',
                              style: const TextStyle(
                                color: Color(0xff667085),
                                height: 1.4,
                              ),
                            ),
                            if (dashboardText(preparation, ['objectifGeneral'], fallback: '').isNotEmpty) ...[
                              const SizedBox(height: 9),
                              Text(
                                'Objectif : ${preparation['objectifGeneral']}',
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _review(preparation, 'corriger'),
                                    child: const Text('Demander une correction'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: () => _review(preparation, 'valider'),
                                    child: const Text('Valider'),
                                  ),
                                ),
                              ],
                            ),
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

class _CorrectionCommentDialog extends StatefulWidget {
  const _CorrectionCommentDialog();

  @override
  State<_CorrectionCommentDialog> createState() =>
      _CorrectionCommentDialogState();
}

class _CorrectionCommentDialogState extends State<_CorrectionCommentDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Demander une correction'),
        content: TextField(
          controller: _controller,
          autofocus: true,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Commentaire obligatoire',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () {
              final comment = _controller.text.trim();
              if (comment.isEmpty) return;
              Navigator.pop(context, comment);
            },
            child: const Text('Envoyer'),
          ),
        ],
      );
}

class AdminUsersPage extends StatefulWidget {
  const AdminUsersPage({super.key});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  final _api = MobileApi();
  late Future<Map<String, dynamic>> _future;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<Map<String, dynamic>> _load() {
    return _api.adminUsers(page: _page);
  }

  Future<void> _refresh() async {
    final request = _load();
    setState(() => _future = request);
    await request;
  }

  void _changePage(int page) {
    setState(() {
      _page = page;
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xffF5F7FB),
        appBar: AppBar(
          title: const Text('Utilisateurs'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xff172033),
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(
                child: CircularProgressIndicator(color: _adminColor),
              );
            }
            if (snapshot.hasError) {
              return DashboardError(
                message: snapshot.error.toString(),
                retry: () => setState(() => _future = _load()),
              );
            }
            final data = snapshot.data!;
            final users = dashboardRecords(data, ['utilisateurs']);
            final total = int.tryParse(data['total']?.toString() ?? '') ?? 0;
            final limit = int.tryParse(data['limit']?.toString() ?? '') ?? 25;
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _AdminIntro(
                    icon: Icons.people_alt_rounded,
                    title: 'Annuaire des utilisateurs',
                    subtitle:
                        '${dashboardText(data, ['total'], fallback: '${users.length}')} compte(s) • consultation des rôles et statuts',
                  ),
                  const SizedBox(height: 12),
                  if (users.isEmpty)
                    const _EmptyAdmin('Aucun utilisateur trouvé.'),
                  ...users.map((user) {
                    final name = [
                      user['prenom'],
                      user['nom'],
                    ]
                        .where((part) => part != null && part.toString().isNotEmpty)
                        .join(' ');
                    final roles = user['roles'] is List
                        ? (user['roles'] as List).join(', ')
                        : user['roles']?.toString() ?? '';
                    final active = user['actif'] == true;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AdminStyle.tint,
                          foregroundColor: _adminColor,
                          child: Text(
                            name.isEmpty ? 'U' : name.characters.first.toUpperCase(),
                          ),
                        ),
                        title: Text(
                          name.isEmpty ? 'Utilisateur' : name,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${dashboardText(user, ['username', 'email'])}'
                          '\n${dashboardText(user, ['profil'], fallback: 'profil')} • $roles',
                        ),
                        isThreeLine: true,
                        trailing: Icon(
                          active ? Icons.check_circle_rounded : Icons.block_rounded,
                          color: active ? _adminColor : const Color(0xffD04B4B),
                        ),
                      ),
                    );
                  }),
                  if (users.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            tooltip: 'Page précédente',
                            onPressed:
                                _page > 1 ? () => _changePage(_page - 1) : null,
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Text(
                            'Page $_page • ${users.length} / $total',
                            style: const TextStyle(color: Color(0xff667085)),
                          ),
                          IconButton(
                            tooltip: 'Page suivante',
                            onPressed: _page * limit < total
                                ? () => _changePage(_page + 1)
                                : null,
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      );
}

class AdminAnnualReportsPage extends StatefulWidget {
  const AdminAnnualReportsPage({super.key});

  @override
  State<AdminAnnualReportsPage> createState() => _AdminAnnualReportsPageState();
}

class _AdminAnnualReportsPageState extends State<AdminAnnualReportsPage> {
  final _api = MobileApi();
  final _formKey = GlobalKey<FormState>();
  final _schoolId = TextEditingController();
  final _yearId = TextEditingController();
  final _sectionId = TextEditingController();
  final _classId = TextEditingController();
  final _optionId = TextEditingController();

  Map<String, dynamic>? _result;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _schoolId.dispose();
    _yearId.dispose();
    _sectionId.dispose();
    _classId.dispose();
    _optionId.dispose();
    super.dispose();
  }

  int? _optionalId(TextEditingController controller) {
    final value = controller.text.trim();
    return value.isEmpty ? null : int.tryParse(value);
  }

  Future<void> _run({required bool calculate}) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final schoolId = int.parse(_schoolId.text.trim());
      final yearId = int.parse(_yearId.text.trim());
      final sectionId = _optionalId(_sectionId);
      final classId = _optionalId(_classId);
      final optionId = _optionalId(_optionId);
      final result = calculate
          ? await _api.calculateAnnualReports(
              schoolId: schoolId,
              schoolYearId: yearId,
              sectionId: sectionId,
              classId: classId,
              optionId: optionId,
            )
          : await _api.adminAnnualReports(
              schoolId: schoolId,
              schoolYearId: yearId,
              sectionId: sectionId,
              classId: classId,
              optionId: optionId,
            );
      if (!mounted) return;
      setState(() {
        _result = result;
        _busy = false;
      });
    } on MobileApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _busy = false;
      });
    }
  }

  String? _requiredId(String? value) {
    final id = int.tryParse(value?.trim() ?? '');
    return id == null || id < 1 ? 'Saisissez un identifiant valide.' : null;
  }

  String? _optionalIdValidator(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final id = int.tryParse(text);
    return id == null || id < 1 ? 'Saisissez un identifiant positif.' : null;
  }

  @override
  Widget build(BuildContext context) {
    final bulletins = _result == null
        ? const <Map<String, dynamic>>[]
        : dashboardRecords(_result!, ['bulletins']);
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FB),
      appBar: AppBar(
        title: const Text('Bulletins annuels'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff172033),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _AdminIntro(
            icon: Icons.assessment_rounded,
            title: 'Calcul et consultation',
            subtitle:
                'Indiquez les identifiants de l’école et de l’année scolaire tels qu’ils existent dans le système.',
          ),
          const SizedBox(height: 14),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _FilterIdField(
                      controller: _schoolId,
                      label: 'ID de l’école',
                      validator: _requiredId,
                    ),
                    _FilterIdField(
                      controller: _yearId,
                      label: 'ID de l’année scolaire',
                      validator: _requiredId,
                    ),
                    _FilterIdField(
                      controller: _sectionId,
                      label: 'ID de la section (facultatif)',
                      validator: _optionalIdValidator,
                    ),
                    _FilterIdField(
                      controller: _classId,
                      label: 'ID de la classe (facultatif)',
                      validator: _optionalIdValidator,
                    ),
                    _FilterIdField(
                      controller: _optionId,
                      label: 'ID de l’option (facultatif)',
                      validator: _optionalIdValidator,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed:
                                _busy ? null : () => _run(calculate: false),
                            icon: const Icon(Icons.search_rounded),
                            label: const Text('Consulter'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed:
                                _busy ? null : () => _run(calculate: true),
                            icon: const Icon(Icons.calculate_rounded),
                            label: const Text('Calculer'),
                          ),
                        ),
                      ],
                    ),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 14),
                        child: LinearProgressIndicator(color: _adminColor),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: const TextStyle(color: Color(0xffB42318)),
            ),
          ],
          if (_result != null) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(2, 22, 2, 8),
              child: Text(
                'Résultat',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
            ),
            if (bulletins.isNotEmpty)
              ...bulletins.map((bulletin) => _BulletinCard(bulletin: bulletin))
            else
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: SelectableText(
                    const JsonEncoder.withIndent('  ').convert(_result),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _FilterIdField extends StatelessWidget {
  const _FilterIdField({
    required this.controller,
    required this.label,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: label),
          validator: validator,
        ),
      );
}

class _BulletinCard extends StatelessWidget {
  const _BulletinCard({required this.bulletin});

  final Map<String, dynamic> bulletin;

  @override
  Widget build(BuildContext context) {
    final student = _record(bulletin, 'eleve');
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AdminStyle.tint,
          foregroundColor: _adminColor,
          child: Icon(Icons.school_rounded),
        ),
        title: Text(
          dashboardText(student, ['nom'], fallback: 'Élève'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          '${dashboardText(bulletin, ['classe'], fallback: 'Classe')}'
          ' • ${dashboardText(bulletin, ['anneeScolaire'], fallback: 'Année scolaire')}'
          '\n${dashboardText(bulletin, ['decision'], fallback: 'Décision non renseignée')}',
        ),
        isThreeLine: true,
        trailing: Text(
          '${dashboardText(bulletin, ['pourcentage'])}%',
          style: const TextStyle(
            color: _adminColor,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
    );
  }
}

class _AdminIntro extends StatelessWidget {
  const _AdminIntro({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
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
            const CircleAvatar(
              radius: 25,
              backgroundColor: AdminStyle.tint,
              foregroundColor: _adminColor,
              child: Icon(Icons.admin_panel_settings_rounded),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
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

class _EmptyAdmin extends StatelessWidget {
  const _EmptyAdmin(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xff667085)),
        ),
      );
}

Map<String, dynamic> _record(Map<String, dynamic> parent, String key) {
  final value = parent[key];
  return value is Map ? Map<String, dynamic>.from(value) : const {};
}
