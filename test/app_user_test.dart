import 'package:flutter_test/flutter_test.dart';
import 'package:to_do_app/models/user.dart';
import 'package:to_do_app/routes/app_routes.dart';

void main() {
  group('dashboard routing by role', () {
    test('routes administrators to the admin dashboard', () {
      final user = AppUser.fromJson({
        'id': 1,
        'username': 'admin01',
        'roles': ['ROLE_ADMIN'],
      });

      expect(AppRoutes.dashboardFor(user), AppRoutes.dashboardAdmin);
    });

    test('routes parents to the parent dashboard', () {
      final user = AppUser.fromJson({
        'id': 2,
        'matricule': 'parent02',
        'roles': ['ROLE_PARENT'],
      });

      expect(AppRoutes.dashboardFor(user), AppRoutes.dashboardParent);
      expect(user.username, 'parent02');
    });

    test('routes teachers and educators to the teacher dashboard', () {
      for (final role in ['ROLE_PROFESSEUR', 'ROLE_ENSEIGNANT']) {
        final user = AppUser.fromJson({
          'id': 3,
          'espace': role,
        });

        expect(AppRoutes.dashboardFor(user), AppRoutes.dashboardProfesseur);
      }
    });

    test('uses the student dashboard when no privileged role is present', () {
      final user = AppUser.fromJson({
        'id': 4,
        'username': 'student04',
        'roles': ['ROLE_ELEVE'],
      });

      expect(AppRoutes.dashboardFor(user), AppRoutes.dashboardEleve);
    });

    test('routes school personnel and the promoteur to their spaces', () {
      for (final role in ['ROLE_AGENT', 'ROLE_PREFET', 'ROLE_DIRECTEUR', 'ROLE_CAISSIER']) {
        expect(
          AppRoutes.dashboardFor(AppUser.fromJson({'roles': [role]})),
          AppRoutes.dashboardPersonnel,
        );
      }
      expect(
        AppRoutes.dashboardFor(AppUser.fromJson({'roles': ['ROLE_PROMOTEUR']})),
        AppRoutes.dashboardAdmin,
      );
    });
  });
}
