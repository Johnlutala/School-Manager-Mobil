import 'package:flutter/material.dart';

import '../Admin/admin_style.dart';
import '../dashboard_shell.dart';

class ProfilParentPage extends StatelessWidget {
  const ProfilParentPage({super.key, required this.parent});

  final Map<String, dynamic> parent;

  static const Color _primary = AdminStyle.text;
  static const Color _background = Color(0xffEEF2F7);
  static const Color _muted = AdminStyle.muted;

  @override
  Widget build(BuildContext context) {
    final name = ['nom', 'postnom', 'prenom']
        .map((key) => dashboardText(parent, [key], fallback: ''))
        .where((part) => part.isNotEmpty)
        .join(' ');

    final fields = <(IconData, String, String)>[
      (Icons.phone_outlined, 'Téléphone', 'telephone'),
      (Icons.mail_outline, 'Adresse e-mail', 'email'),
      (Icons.location_on_outlined, 'Adresse', 'adresse'),
      (Icons.work_outline, 'Profession', 'profession'),
      (Icons.people_outline, 'Lien familial', 'type'),
    ];

    return Container(
      color: _background,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Carte d'identité
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AdminStyle.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name.isEmpty ? 'Parent' : name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Profil du parent',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // En-tête de section
          const Row(
            children: [
              Text(
                'Informations personnelles',
                style: TextStyle(
                  color: _primary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Spacer(),
              Icon(
                Icons.info_outline,
                color: _muted,
                size: 19,
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Informations du parent
          for (int i = 0; i < fields.length; i++) ...[
            _ParentInfo(
              icon: fields[i].$1,
              label: fields[i].$2,
              value: dashboardText(
                parent,
                [fields[i].$3],
                fallback: 'Non renseigné',
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _ParentInfo extends StatelessWidget {
  const _ParentInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: AdminStyle.border,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AdminStyle.tint,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              color: AdminStyle.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AdminStyle.muted,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AdminStyle.text,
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
