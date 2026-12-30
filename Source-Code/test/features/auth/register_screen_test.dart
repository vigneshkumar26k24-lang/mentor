import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/auth/presentation/screens/register_screen.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';
import 'package:mentorio/features/profile/data/models/user_profile_model.dart';

void main() {
  group('UserProfileModel security serialization', () {
    test('always serializes new users with role=user and isAdmin=false', () {
      const model = UserProfileModel(
        id: 'uid-42',
        name: '  Alex Morgan  ',
        email: ' alex@example.com ',
        phone: ' +1 555 010 2030 ',
        role: 'admin', // Ignored by toNewUserFirestoreJson().
      );

      final payload = model.toNewUserFirestoreJson();
      expect(payload['uid'], 'uid-42');
      expect(payload['displayName'], 'Alex Morgan');
      expect(payload['email'], 'alex@example.com');
      expect(payload['phone'], '+1 555 010 2030');
      expect(payload['role'], 'user');
      expect(payload['isAdmin'], isFalse);
      expect(payload['createdAt'], isA<String>());
    });
  });

  group('AuthController.signUp', () {
    late UserRoleController roleController;
    late AuthController authController;

    setUp(() {
      roleController = UserRoleController(storage: InMemoryStorageService());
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

    test('validates name, email, phone, and password', () async {
      expect(
        await authController.signUp(
          displayName: 'A',
          email: 'alex@example.com',
          phone: '+1 555 010 2030',
          password: 'password123',
        ),
        isA<ErrorResult<UserRole>>(),
      );
      expect(
        await authController.signUp(
          displayName: 'Alex Morgan',
          email: 'bad-email',
          phone: '+1 555 010 2030',
          password: 'password123',
        ),
        isA<ErrorResult<UserRole>>(),
      );
      expect(
        await authController.signUp(
          displayName: 'Alex Morgan',
          email: 'alex@example.com',
          phone: '123',
          password: 'password123',
        ),
        isA<ErrorResult<UserRole>>(),
      );
      expect(
        await authController.signUp(
          displayName: 'Alex Morgan',
          email: 'alex@example.com',
          phone: '+1 555 010 2030',
          password: '123',
        ),
        isA<ErrorResult<UserRole>>(),
      );
    });

    test('registers strictly as User and stores profile locally in demo mode',
        () async {
      await roleController.setRole(UserRole.admin);
      final result = await authController.signUp(
        displayName: 'Alex Morgan',
        email: 'alex@example.com',
        phone: '+1 555 010 2030',
        password: 'password123',
      );

      expect(result, isA<Success<UserRole>>());
      expect(
        result.fold(onSuccess: (role) => role, onFailure: (_) => UserRole.admin),
        UserRole.user,
      );
      expect(roleController.isAdmin, isFalse);
      expect(authController.currentProfile?.name, 'Alex Morgan');
      expect(authController.currentProfile?.phone, '+1 555 010 2030');
      expect(authController.currentProfile?.role, 'user');
    });
  });

  testWidgets('RegisterScreen captures name, email, phone, and password',
      (tester) async {
    final roleController = UserRoleController(storage: InMemoryStorageService());
    final authController = AuthController(
      logger: const AppLogger(enabled: false),
      firebaseService: FirebaseService(logger: const AppLogger(enabled: false)),
      roleController: roleController,
    );
    addTearDown(authController.dispose);
    addTearDown(roleController.dispose);

    UserRole? createdRole;
    await tester.pumpWidget(
      MaterialApp(
        home: RegisterScreen(
          authController: authController,
          onAccountCreated: (role) => createdRole = role,
          onNavigateToLogin: () {},
        ),
      ),
    );

    expect(find.text('Create User Account'), findsOneWidget);
    expect(find.text('Phone Number'), findsOneWidget);
    expect(find.textContaining('standard Users'), findsOneWidget);

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();
    expect(find.text('Phone number is required.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name'),
      'Alex Morgan',
    );
    await tester.enterText(find.byType(AuthEmailField), 'alex@example.com');
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone Number'),
      '+1 555 010 2030',
    );
    await tester.enterText(find.byType(AuthPasswordField).at(0), 'password123');
    await tester.enterText(find.byType(AuthPasswordField).at(1), 'password123');

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(createdRole, UserRole.user);
    expect(authController.currentProfile?.email, 'alex@example.com');
    expect(authController.currentProfile?.phone, '+1 555 010 2030');
  });
}
