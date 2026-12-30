import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:mentorio/features/auth/presentation/widgets/auth_form_fields.dart';

class _StubRecoveryAuthController extends AuthController {
  _StubRecoveryAuthController({
    required super.logger,
    required super.firebaseService,
    required super.roleController,
  });

  Result<void> resetResult = const Success<void>(null);
  Result<void> verificationSendResult = const Success<void>(null);
  Result<bool> verificationRefreshResult = const Success<bool>(false);
  Result<void> signOutResult = const Success<void>(null);

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async => resetResult;

  @override
  Future<Result<void>> sendEmailVerification() async => verificationSendResult;

  @override
  Future<Result<bool>> refreshEmailVerification() async =>
      verificationRefreshResult;

  @override
  Future<Result<void>> signOut() async => signOutResult;
}

_StubRecoveryAuthController _createStubController() {
  return _StubRecoveryAuthController(
    logger: const AppLogger(enabled: false),
    firebaseService: FirebaseService(logger: const AppLogger(enabled: false)),
    roleController: UserRoleController(storage: InMemoryStorageService()),
  );
}

void main() {
  testWidgets(
      'ForgotPasswordScreen validates email and displays success/error banners',
      (tester) async {
    final controller = _createStubController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: ForgotPasswordScreen(
          authController: controller,
          onBackToLogin: () {},
        ),
      ),
    );

    await tester.tap(find.text('Send Reset Email'));
    await tester.pumpAndSettle();
    expect(find.text('Email is required.'), findsOneWidget);

    await tester.enterText(find.byType(AuthEmailField), 'bad-email');
    await tester.tap(find.text('Send Reset Email'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);

    controller.resetResult = const ErrorResult<void>(
      AuthFailure(message: 'Network error. Check your internet connection.'),
    );
    await tester.enterText(find.byType(AuthEmailField), 'alex@example.com');
    await tester.tap(find.text('Send Reset Email'));
    await tester.pumpAndSettle();
    expect(
      find.text('Network error. Check your internet connection.'),
      findsOneWidget,
    );

    controller.resetResult = const Success<void>(null);
    await tester.tap(find.text('Send Reset Email'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Password reset link sent'), findsOneWidget);
    expect(find.text('Resend Reset Email'), findsOneWidget);
  });

  testWidgets(
      'VerifyEmailScreen handles resend, check status, and logout feedback',
      (tester) async {
    final controller = _createStubController();
    addTearDown(controller.dispose);
    var continued = false;
    var signedOut = false;

    await tester.pumpWidget(
      MaterialApp(
        home: VerifyEmailScreen(
          authController: controller,
          onContinue: () => continued = true,
          onSignedOut: () => signedOut = true,
        ),
      ),
    );

    // Resend shows success message.
    await tester.tap(find.text('Resend Verification Email'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Verification email sent'), findsOneWidget);

    // Unverified check shows clear error message.
    controller.verificationRefreshResult = const Success<bool>(false);
    await tester.tap(find.text("I've Verified My Email"));
    await tester.pumpAndSettle();
    expect(find.textContaining('not verified yet'), findsOneWidget);
    expect(continued, isFalse);

    // Verified check triggers continuation.
    controller.verificationRefreshResult = const Success<bool>(true);
    await tester.tap(find.text("I've Verified My Email"));
    await tester.pumpAndSettle();
    expect(continued, isTrue);

    // Failed logout displays error banner instead of silently navigating.
    controller.signOutResult = const ErrorResult<void>(
      AuthFailure(message: 'Unable to sign out right now.'),
    );
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(find.text('Unable to sign out right now.'), findsOneWidget);
    expect(signedOut, isFalse);

    // Successful logout calls callback.
    controller.signOutResult = const Success<void>(null);
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();
    expect(signedOut, isTrue);
  });
}
