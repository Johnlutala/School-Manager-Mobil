
import 'package:flutter/material.dart';

class MessagesProfesseurPage extends StatelessWidget {
  const MessagesProfesseurPage({super.key});

  static const Color primary = Color(0xff25324B);
  static const Color accent = Color(0xff356AE6);
  static const Color background = Color(0xffF5F7FB);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: background,
      child: Column(
        children: [
          // En-tête
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Messages',
                        style: TextStyle(
                          color: primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.mark_email_unread_outlined,
                      color: accent,
                      size: 25,
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                const Text(
                  'Consultez vos échanges et communications.',
                  style: TextStyle(
                    color: Color(0xff667085),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),

          // Zone de contenu
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 105,
                      height: 105,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .09),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.forum_outlined,
                        color: accent,
                        size: 49,
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Aucun message',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: primary,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 9),

                    const Text(
                      'Vous n’avez pas encore reçu de message.\n'
                      'Les communications de la direction et '
                      'vos échanges apparaîtront ici.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xff667085),
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: 22),

                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xffEAF1FF),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: accent,
                            size: 17,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Messagerie en attente de connexion',
                            style: TextStyle(
                              color: accent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
