
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../api/authentification.dart';
import '../models/user.dart';
import 'messaging_inbox.dart';
import '../routes/app_routes.dart';

class DashboardShell extends StatefulWidget {
  const DashboardShell({
    super.key,
    required this.title,
    required this.child,
    required this.color,
    this.authenticationApi = const AuthenticationApi(),
    this.bottomNavigationBar,
    this.showAppBar = true,
  });

  final String title;
  final Widget child;
  final Color color;
  final AuthenticationApi authenticationApi;
  final Widget? bottomNavigationBar;
  final bool showAppBar;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  bool _loggingOut = false;

  // --------------------------------------------------
  // CONFIRMATION DE DECONNEXION
  // --------------------------------------------------

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Column(
            children: [
              CircleAvatar(
                radius: 29,
                backgroundColor: Color(0xffFEECEC),
                child: Icon(
                  Icons.logout_rounded,
                  color: Color(0xffD32F2F),
                  size: 28,
                ),
              ),
              SizedBox(height: 14),
              Text(
                'Confirmation de déconnexion',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xff172033),
                ),
              ),
            ],
          ),
          content: Text(
            'Voulez-vous vraiment quitter ${widget.title} ?',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xff667085),
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          actions: [
            OutlinedButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xff344054),
                side: const BorderSide(
                  color: Color(0xffD0D5DD),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 11,
                ),
              ),
              child: const Text('Annuler'),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              icon: const Icon(
                Icons.logout_rounded,
                size: 17,
              ),
              label: const Text('Se déconnecter'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xffD32F2F),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    while (mounted) {
      setState(() => _loggingOut = true);
      try {
        await widget.authenticationApi.logout();
        if (mounted) Get.offAllNamed(AppRoutes.login);
        return;
      } on AuthenticationException catch (error) {
        if (!mounted) return;
        final retry = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Déconnexion du serveur impossible'),
            content: Text(
              '${error.message}\n\n'
              'La session reste ouverte tant que le serveur ne confirme '
              'pas la déconnexion.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Annuler'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Réessayer'),
              ),
            ],
          ),
        );
        if (retry != true) return;
      } finally {
        if (mounted) setState(() => _loggingOut = false);
      }
    }
  }

  // --------------------------------------------------
  // CONSTRUCTION
  // --------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xffF5F7FB),
      appBar: !widget.showAppBar ? null : AppBar(
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xff172033),
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        actions: [
          // NOTIFICATIONS
          const MessageBell(),

          // DECONNEXION
          IconButton(
            tooltip: 'Déconnexion',
            onPressed: _loggingOut ? null : _confirmLogout,
            icon: _loggingOut
                ? const SizedBox(
                    width: 23,
                    height: 23,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.logout_rounded,
                    color: Color(0xffD32F2F),
                    size: 23,
                  ),
          ),

          const SizedBox(width: 5),
        ],
      ),
      body: widget.child,
      bottomNavigationBar: widget.bottomNavigationBar,
    );
  }
}

// --------------------------------------------------
// EN-TETE DU DASHBOARD
// --------------------------------------------------

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.user,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  final AppUser? user;
  final String title;
  final String subtitle;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final fullName =
        '${user?.firstname ?? ''} ${user?.lastname ?? ''}'.trim();

    final name = fullName.isEmpty
        ? user?.username ?? 'Utilisateur'
        : fullName;

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: .22),
            blurRadius: 18,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Bonjour, $name',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .85),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            icon,
            size: 62,
            color: Colors.white.withValues(alpha: .25),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------
// INDICATEUR DU DASHBOARD
// --------------------------------------------------

class DashboardMetric extends StatelessWidget {
  const DashboardMetric({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xff667085),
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

// --------------------------------------------------
// ERREUR DU DASHBOARD
// --------------------------------------------------

class DashboardError extends StatelessWidget {
  const DashboardError({
    super.key,
    required this.message,
    required this.retry,
  });

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: Color(0xffD04B4B),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: retry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

// --------------------------------------------------
// NOTIFICATION
// --------------------------------------------------

// --------------------------------------------------
// EXTRACTION DES LISTES DE DONNEES
// --------------------------------------------------

List<Map<String, dynamic>> dashboardRecords(
  Map<String, dynamic> data,
  List<String> keys,
) {
  for (final key in keys) {
    final value = data[key];

    if (value is List) {
      return value
          .whereType<Map>()
          .map(
            (item) => Map<String, dynamic>.from(item),
          )
          .toList();
    }
  }

  return const [];
}

// --------------------------------------------------
// EXTRACTION DES TEXTES
// --------------------------------------------------

String dashboardText(
  Map<String, dynamic> data,
  List<String> keys, {
  String fallback = '—',
}) {
  for (final key in keys) {
    final value = data[key]?.toString().trim();

    if (value != null && value.isNotEmpty) {
      return value;
    }
  }

  return fallback;
}
