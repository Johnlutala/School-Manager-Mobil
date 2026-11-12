import 'package:get/get.dart';

import '../models/user.dart';
import '../pages/dashboard_admin.dart';
import '../pages/dashboard_eleve.dart';
import '../pages/dashboard_parent.dart';
import '../pages/dashboard_professeur.dart';
import '../pages/home_page.dart';
import '../security/login.dart';

class AppRoutes {
  AppRoutes._();

  static const login = '/login';
  static const home = '/home';
  static const dashboardEleve = '/dashboard/eleve';
  static const dashboardParent = '/dashboard/parent';
  static const dashboardProfesseur = '/dashboard/professeur';
  static const dashboardAdmin = '/dashboard/admin';

  static String dashboardFor(AppUser user) => switch (user.dashboardRole) {
        'admin' => dashboardAdmin,
        'parent' => dashboardParent,
        'professeur' => dashboardProfesseur,
        _ => dashboardEleve,
      };

  static List<GetPage<dynamic>> pages() {
    return [
      GetPage(name: login, page: () => const LoginPage()),
      GetPage(name: home, page: () => const HomePage()),
      GetPage(name: dashboardEleve, page: () => const DashboardEleve()),
      GetPage(name: dashboardParent, page: () => const DashboardParent()),
      GetPage(
        name: dashboardProfesseur,
        page: () => const DashboardProfesseur(),
      ),
      GetPage(name: dashboardAdmin, page: () => const DashboardAdmin()),
    ];
  }
}
