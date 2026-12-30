import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/auth/presentation/screens/admin_login_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/login_screen.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';

AuthController _createAuthController() {
  return AuthController(
    logger: const AppLogger(enabled: false),
    firebaseService: FirebaseService(logger: const AppLogger(enabled: false)),
    roleController: UserRoleController(storage: InMemoryStorageService()),
  );
}

class _FailingAuthController extends AuthController {
  _FailingAuthController({
    required super.logger,
    required super.firebaseService,
    required super.roleController,
  });

  @override
  Future<Result<UserRole>> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    return const ErrorResult<UserRole>(
      AuthFailure(message: 'Invalid email or password.'),
    );
  }
}

void main() {
  testWidgets('normal user login validates fields and toggles password',
      (tester) async {
    final authController = _createAuthController();
    addTearDown(authController.dispose);
    UserRole? authenticatedRole;

    await tester.pumpWidget(
      MaterialApp(
        home: LoginScreen(
          authController: authController,
          onAuthenticated: (role) => authenticatedRole = role,
          onNavigateToRegister: () {},
          onNavigateToAdminLogin: () {},
          onViewOnboarding: () {},
        ),
      ),
    );

    expect(find.text('Log In to Mentorio'), findsOneWidget);
    expect(find.text('Administrator? Admin Portal Login'), findsOneWidget);

    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);

    await tester.enterText(find.byType(AuthEmailField), 'invalid-email');
    await tester.enterText(find.byType(AuthPasswordField), '12345');
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(
      find.text('Password must be at least 6 characters.'),
      findsOneWidget,
    );

    final passwordTextField = find.byType(TextField).at(1);
    expect(tester.widget<TextField>(passwordTextField).obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordTextField).obscureText, isFalse);
    await tester.tap(find.byTooltip('Hide password'));
    await tester.pump();
    expect(tester.widget<TextField>(passwordTextField).obscureText, isTrue);

    await tester.enterText(find.byType(AuthEmailField), 'alex@example.com');
    await tester.enterText(find.byType(AuthPasswordField), 'password123');
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(authenticatedRole, UserRole.user);
  });

  testWidgets('admin login has a separate experience and shows error banners',
      (tester) async {
    final storage = InMemoryStorageService();
    final roleController = UserRoleController(storage: storage);
    final authController = _FailingAuthController(
      logger: const AppLogger(enabled: false),
      firebaseService: FirebaseService(logger: const AppLogger(enabled: false)),
      roleController: roleController,
    );
    addTearDown(authController.dispose);
    addTearDown(roleController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminLoginScreen(
          authController: authController,
          onAuthenticated: (_) {},
          onNavigateToUserLogin: () {},
          onNavigateToAuthEntry: () {},
        ),
      ),
    );

    expect(find.text('Administrator Sign In'), findsOneWidget);
    expect(find.text('Not an administrator? User Login'), findsOneWidget);

    await tester.enterText(find.byType(AuthEmailField), 'admin@example.com');
    await tester.enterText(find.byType(AuthPasswordField), 'admin123');
    await tester.tap(find.text('Sign In to Admin Portal'));
    await tester.pumpAndSettle();

    expect(find.text('Invalid email or password.'), findsOneWidget);
  });

  testWidgets('admin login authenticates as admin on valid credentials',
      (tester) async {
    final authController = _createAuthController();
    addTearDown(authController.dispose);
    UserRole? authenticatedRole;

    await tester.pumpWidget(
      MaterialApp(
        home: AdminLoginScreen(
          authController: authController,
          onAuthenticated: (role) => authenticatedRole = role,
          onNavigateToUserLogin: () {},
          onNavigateToAuthEntry: () {},
        ),
      ),
    );

    await tester.enterText(find.byType(AuthEmailField), 'admin@example.com');
    await tester.enterText(find.byType(AuthPasswordField), 'admin123');
    await tester.tap(find.text('Sign In to Admin Portal'));
    await tester.pumpAndSettle();

    expect(authenticatedRole, UserRole.admin);
  });
}
