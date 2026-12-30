import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';

void main() {
  group('AuthController (local development mode)', () {
    late InMemoryStorageService storage;
    late UserRoleController roleController;
    late AuthController authController;

    setUp(() {
      storage = InMemoryStorageService();
      roleController = UserRoleController(storage: storage);
      authController = AuthController(
        logger: const AppLogger(enabled: false),
        firebaseService: FirebaseService(logger: const AppLogger(enabled: false)),
        roleController: roleController,
      );
    });

    tearDown(() {
      authController.dispose();
      roleController.dispose();
    });

    test('rejects malformed emails before sign-in', () async {
      final result = await authController.signIn(
        email: 'not-an-email',
        password: 'password123',
        expectedRole: UserRole.user,
      );
      expect(result, isA<ErrorResult<UserRole>>());
      expect(roleController.role, UserRole.user);
    });

    test('rejects passwords shorter than 6 characters', () async {
      final result = await authController.signIn(
        email: 'alex@example.com',
        password: '12345',
        expectedRole: UserRole.user,
      );
      expect(result, isA<ErrorResult<UserRole>>());
      expect(
        result.fold(onSuccess: (_) => '', onFailure: (failure) => failure.message),
        contains('at least 6 characters'),
      );
    });

    test('signs in separately to user and admin workspaces', () async {
      final adminResult = await authController.signIn(
        email: 'admin@example.com',
        password: 'admin123',
        expectedRole: UserRole.admin,
      );
      expect(adminResult, isA<Success<UserRole>>());
      expect(roleController.isAdmin, isTrue);

      await authController.signOut();
      expect(roleController.isAdmin, isFalse);

      final userResult = await authController.signIn(
        email: 'alex@example.com',
        password: 'password123',
        expectedRole: UserRole.user,
      );
      expect(userResult, isA<Success<UserRole>>());
      expect(roleController.isAdmin, isFalse);
    });

    test('validates email before sending password reset email', () async {
      final invalid = await authController.sendPasswordResetEmail('bad-email');
      expect(invalid, isA<ErrorResult<void>>());

      final unconfigured =
          await authController.sendPasswordResetEmail('alex@example.com');
      expect(unconfigured, isA<ErrorResult<void>>());
      expect(
        unconfigured.fold(
          onSuccess: (_) => '',
          onFailure: (failure) => failure.code ?? '',
        ),
        'firebase-not-configured',
      );
    });

    test('returns clear results for verification and logout in demo mode',
        () async {
      expect(authController.hasPersistedSession, isFalse);
      expect(authController.isEmailVerified, isTrue);

      final sendResult = await authController.sendEmailVerification();
      expect(sendResult, isA<ErrorResult<void>>());

      final refreshResult = await authController.refreshEmailVerification();
      expect(refreshResult, isA<Success<bool>>());

      final signOutResult = await authController.signOut();
      expect(signOutResult, isA<Success<void>>());
    });
  });

  group('Separate authentication routes', () {
    test('user, admin login, recovery, and verification routes are public', () {
      expect(AppRoutes.isPublicRoute(AppRoutes.authEntry), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.login), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.adminLogin), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.forgotPassword), isTrue);
      expect(AppRoutes.isPublicRoute(AppRoutes.verifyEmail), isTrue);
      expect(AppRoutes.isAdminRoute(AppRoutes.adminLogin), isFalse);
      expect(AppRoutes.isAdminRoute(AppRoutes.adminDashboard), isTrue);
      expect(AppRoutes.login, isNot(AppRoutes.adminLogin));
    });
  });
}
