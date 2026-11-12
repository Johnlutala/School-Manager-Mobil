
import 'package:flutter/material.dart';

import '../api/mobile_api.dart';
import '../models/user.dart';

const _primary = Color(0xFF4546A5);
const _primaryDark = Color(0xFF30316F);
const _background = Color(0xFFF5F6FA);
const _text = Color(0xFF252641);
const _muted = Color(0xFF85879A);
const _border = Color(0xFFE9EAF2);
const _green = Color(0xFF399B7A);

class ProfilElevePage extends StatefulWidget {
  const ProfilElevePage({
    super.key,
    required this.user,
  });

  final AppUser? user;

  @override
  State<ProfilElevePage> createState() => _ProfilElevePageState();
}

class _ProfilElevePageState extends State<ProfilElevePage> {
  final _api = MobileApi();
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _api.me();
  }

  Future<void> _reload() async {
    final request = _api.me();
    setState(() => _future = request);
    await request;
  }

  String _value(
    Map<String, dynamic> data,
    List<String> keys, {
    String fallback = 'Non renseigné',
  }) {
    for (final key in keys) {
      final value = data[key];

      if (value is Map) {
        final nested = value['nom'] ??
            value['name'] ??
            value['libelle'] ??
            value['intitule'] ??
            value['titre'];

        if (nested != null && nested.toString().trim().isNotEmpty) {
          return nested.toString().trim();
        }
      }

      if (value != null &&
          value is! Map &&
          value is! List &&
          value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return fallback;
  }

  Map<String, dynamic> _profileData(Map<String, dynamic> response) {
    for (final key in [
      'user',
      'utilisateur',
      'eleve',
      'profil',
      'student',
    ]) {
      final value = response[key];

      if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
    }

    return response;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mon profil',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Mes informations personnelles',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFFDCDCF3),
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: _primary),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEDEDF9),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.cloud_off_rounded,
                        color: _primary,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Profil indisponible',
                      style: TextStyle(
                        color: _text,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Nous ne parvenons pas à récupérer tes informations. '
                      'Vérifie ta connexion puis réessaie.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Réessayer'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final response = snapshot.data ?? {};
          final data = _profileData(response);

          final nom = _value(
            data,
            ['nom', 'lastname', 'lastName'],
            fallback: user?.lastname.isNotEmpty == true
                ? user!.lastname
                : 'Non renseigné',
          );

          final postnom = _value(data, ['postnom', 'postNom']);

          final prenom = _value(
            data,
            ['prenom', 'firstname', 'firstName'],
            fallback: user?.firstname.isNotEmpty == true
                ? user!.firstname
                : 'Non renseigné',
          );

          final email = _value(
            data,
            ['email', 'mail'],
            fallback: user?.username.isNotEmpty == true
                ? user!.username
                : 'Non renseigné',
          );

          final identifiant = _value(
            data,
            ['matricule', 'username', 'identifiant'],
            fallback: user?.username.isNotEmpty == true
                ? user!.username
                : 'Non renseigné',
          );

          final nomComplet = [
            nom,
            if (postnom != 'Non renseigné') postnom,
            prenom,
          ].where((part) => part != 'Non renseigné').join(' ');

          final ecole = _value(
            data,
            ['ecole', 'etablissement', 'school', 'ecoleNom'],
          );

          final section = _value(data, ['section', 'sectionNom']);
          final classe = _value(data, ['classe', 'class', 'classeNom']);
          final option = _value(data, ['option', 'optionNom']);

          return RefreshIndicator(
            onRefresh: _reload,
            color: _primary,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
              children: [
                _ProfileHeader(
                  name: nomComplet.isEmpty ? 'Élève' : nomComplet,
                  identifier: identifiant,
                ),
                const SizedBox(height: 22),

                const _SectionTitle(
                  title: 'Informations personnelles',
                  subtitle: 'Identité et coordonnées du compte',
                  icon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: 12),

                _InfoCard(
                  items: [
                    _InfoItem(
                      icon: Icons.badge_outlined,
                      label: 'Nom',
                      value: nom,
                    ),
                    _InfoItem(
                      icon: Icons.person_outline_rounded,
                      label: 'Postnom',
                      value: postnom,
                    ),
                    _InfoItem(
                      icon: Icons.account_circle_outlined,
                      label: 'Prénom',
                      value: prenom,
                    ),
                    _InfoItem(
                      icon: Icons.alternate_email_rounded,
                      label: 'Identifiant',
                      value: identifiant,
                    ),
                    _InfoItem(
                      icon: Icons.mail_outline_rounded,
                      label: 'Adresse e-mail',
                      value: email,
                      isLast: true,
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                const _SectionTitle(
                  title: 'Informations scolaires',
                  subtitle: 'Ton établissement et ton affectation',
                  icon: Icons.school_outlined,
                ),
                const SizedBox(height: 12),

                _InfoCard(
                  items: [
                    _InfoItem(
                      icon: Icons.account_balance_outlined,
                      label: 'Établissement',
                      value: ecole,
                    ),
                    _InfoItem(
                      icon: Icons.category_outlined,
                      label: 'Section',
                      value: section,
                    ),
                    _InfoItem(
                      icon: Icons.class_outlined,
                      label: 'Classe',
                      value: classe,
                    ),
                    _InfoItem(
                      icon: Icons.menu_book_outlined,
                      label: 'Option',
                      value: option,
                      isLast: true,
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDEDF9),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFDFDFF4),
                    ),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: _primary,
                        size: 21,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pour toute correction de tes informations, '
                          'rapproche-toi de l’administration de ton établissement.',
                          style: TextStyle(
                            color: _primaryDark,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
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
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.identifier,
  });

  final String name;
  final String identifier;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_primaryDark, _primary, Color(0xFF7473C4)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.16),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: 86,
            height: 86,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.65),
                width: 1.5,
              ),
            ),
            child: const CircleAvatar(
              backgroundColor: Color(0xFFF0F0FB),
              child: Icon(
                Icons.person_rounded,
                color: _primary,
                size: 48,
              ),
            ),
          ),
          const SizedBox(height: 15),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.20),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.badge_outlined,
                  size: 15,
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    identifier,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.verified_user_outlined,
                color: Color(0xFFD8F5E8),
                size: 15,
              ),
              SizedBox(width: 6),
              Text(
                'Espace élève',
                style: TextStyle(
                  color: Color(0xFFE6E6FA),
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFEAEAF8),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: _primary, size: 22),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _text,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoItem {
  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool isLast;
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.items});

  final List<_InfoItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: _border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.018),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          for (final item in items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F1FA),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(
                      item.icon,
                      color: _primary,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.label,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.value,
                          softWrap: true,
                          style: const TextStyle(
                            color: _text,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (item.value != 'Non renseigné')
                    const Padding(
                      padding: EdgeInsets.only(top: 9, left: 8),
                      child: Icon(
                        Icons.check_circle_rounded,
                        color: _green,
                        size: 16,
                      ),
                    ),
                ],
              ),
            ),
            if (!item.isLast)
              const Divider(
                height: 1,
                thickness: 0.7,
                color: _border,
                indent: 48,
              ),
          ],
        ],
      ),
    );
  }
}
