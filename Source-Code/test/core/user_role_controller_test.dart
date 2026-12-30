import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/services/storage_service.dart';

void main() {
  group('UserRoleController & AppRoutes', () {
    test('defaults to normal user and persists admin role switch', () async {
      final storage = InMemoryStorageService();
      final controller = UserRoleController(storage: storage);

      expect(controller.role, UserRole.user);
      expect(controller.isAdmin, isFalse);

      await controller.setRole(UserRole.admin);
      expect(controller.isAdmin, isTrue);

      final reloaded = UserRoleController(storage: storage);
      await reloaded.loadRole();
      expect(reloaded.role, UserRole.admin);

      await reloaded.toggleRole();
      expect(reloaded.role, UserRole.user);

      controller.dispose();
      reloaded.dispose();
    });

    test('identifies admin routes accurately', () {
      expect(AppRoutes.isAdminRoute(AppRoutes.adminDashboard), isTrue);
      expect(AppRoutes.isAdminRoute(AppRoutes.adminUsers), isTrue);
      expect(AppRoutes.isAdminRoute(AppRoutes.adminSettings), isTrue);
      expect(AppRoutes.isAdminRoute(AppRoutes.home), isFalse);
      expect(AppRoutes.isAdminRoute(AppRoutes.mentors), isFalse);
    });
  });
}
