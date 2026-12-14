import 'package:flutter/material.dart';

import 'Parent/message_parent.dart';
import 'dashboard_shell.dart';

class DashboardPersonnel extends StatelessWidget {
  const DashboardPersonnel({super.key});

  @override
  Widget build(BuildContext context) => const DashboardShell(
        title: 'Espace personnel',
        color: Color(0xff075E54),
        child: MessagesParentPage(isParent: false),
      );
}
