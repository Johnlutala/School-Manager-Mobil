
import 'package:flutter/material.dart';

class ProfilProfesseurPage extends StatelessWidget {
  const ProfilProfesseurPage({
    super.key,
    required this.teacher,
  });

  final Map<String, dynamic> teacher;

  static const Color primary = Color(0xff25324B);
  static const Color accent = Color(0xff356AE6);
  static const Color background = Color(0xffF5F7FB);

  String _value(dynamic value) {
    if (value == null) return '';

    if (value is Map) {
      return (value['nom'] ??
              value['libelle'] ??
              value['name'] ??
              '')
          .toString();
    }

    return value.toString();
  }

  Widget _infoItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: .08),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xff98A2B3),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value.isEmpty ? 'Non renseigné' : value,
                  style: const TextStyle(
                    fontSize: 14,
                    color: primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ecole = teacher['ecole'] is Map
        ? Map<String, dynamic>.from(teacher['ecole'])
        : <String, dynamic>{};

    final nom = [
      _value(teacher['nom']),
      _value(teacher['postnom']),
      _value(teacher['prenom']),
    ].where((v) => v.isNotEmpty).join(' ');

    final nomComplet = nom.isEmpty ? 'Professeur' : nom;

    return Container(
      color: background,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // En-tête du profil
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 43,
                  backgroundColor: Colors.white.withValues(alpha: .15),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  nomComplet,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                 'Matricule : ${_value(teacher['matricule'])}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Profil :  PROFESSEUR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'Informations personnelles',
            style: TextStyle(
              color: primary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 10),

          _sectionCard([
            _infoItem(
              icon: Icons.person_outline_rounded,
              label: 'Nom',
              value: _value(teacher['nom']),
            ),
            _infoItem(
              icon: Icons.person_outline_rounded,
              label: 'Postnom',
              value: _value(teacher['postnom']),
            ),
            _infoItem(
              icon: Icons.person_outline_rounded,
              label: 'Prénom',
              value: _value(teacher['prenom']),
            ),
            _infoItem(
              icon: Icons.badge_outlined,
              label: 'Matricule',
              value: _value(teacher['matricule']),
            ),
            _infoItem(
              icon: Icons.phone_outlined,
              label: 'Téléphone',
              value: _value(teacher['telephone']),
            ),
            _infoItem(
              icon: Icons.email_outlined,
              label: 'Adresse e-mail',
              value: _value(teacher['email']),
            ),
          ]),

          const SizedBox(height: 22),

          const Text(
            'Informations professionnelles',
            style: TextStyle(
              color: primary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 10),

          _sectionCard([
            _infoItem(
              icon: Icons.work_outline_rounded,
              label: 'Spécialité',
              value: _value(teacher['specialite']),
            ),
            _infoItem(
              icon: Icons.account_balance_outlined,
              label: 'Établissement',
              value: _value(ecole['nom']),
            ),
            _infoItem(
              icon: Icons.school_outlined,
              label: 'Section',
              value: _value(teacher['section']),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _sectionCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xffE9EDF4),
        ),
      ),
      child: Column(children: children),
    );
  }
}
