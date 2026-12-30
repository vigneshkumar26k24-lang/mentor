import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firebase_auth_service.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/utils/validators.dart';

/// Coordinates Firebase Authentication for the separate User and Admin login
/// experiences, including client validation and server-verified role checks.
///
/// When Firebase has not been configured yet (`FirebaseService.isInitialized ==
/// false`), local workspace access is allowed so the template stays runnable
/// for development and widget tests.
class AuthController extends ChangeNotifier {
  AuthController({
    required this.logger,
    required FirebaseService firebaseService,
    required UserRoleController roleController,
    FirebaseAuthService? authService,
  })  : _firebaseService = firebaseService,
        _roleController = roleController,
        _authService = authService ?? firebaseService.auth;

  final LoggerService logger;
  final FirebaseService _firebaseService;
  final UserRoleController _roleController;
  final FirebaseAuthService _authService;

  StreamSubscription<User?>? _authSubscription;
  User? _user;
  bool _initialized = false;
  bool _disposed = false;

  /// True in local development mode or when a Firebase Auth user is signed in.
  bool get isAuthenticated => !_firebaseService.isInitialized || _user != null;

  bool get isFirebaseConfigured => _firebaseService.isInitialized;

  User? get currentUser => _user;

  /// Attaches the Firebase auth state listener and restores the current user.
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    if (!_firebaseService.isInitialized) {
      _notify();
      return;
    }

    _user = _authService.currentUser;
    _authSubscription = _authService.authStateChanges.listen(
      (user) {
        if (_disposed) {
          return;
        }
        _user = user;
        if (user == null && _roleController.isAdmin) {
          unawaited(_roleController.setRole(UserRole.user));
        }
        _notify();
      },
    );
    _notify();
  }

  /// Signs in with email/password for the requested [expectedRole].
  ///
  /// Admin sign-in is only accepted after Firebase confirms administrator
  /// privileges via custom claims or the Firestore user profile. On any role
  /// verification failure the Firebase session is signed back out immediately.
  Future<Result<UserRole>> signIn({
    required String email,
    required String password,
    required UserRole expectedRole,
  }) async {
    final emailError = Validators.email(email);
    if (emailError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: emailError));
    }
    final passwordError = Validators.password(password);
    if (passwordError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: passwordError));
    }

    if (!_firebaseService.isInitialized) {
      await _roleController.setRole(expectedRole);
      _notify();
      return Success<UserRole>(expectedRole);
    }

    final signInResult = await _authService.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    switch (signInResult) {
      case ErrorResult<User>(:final failure):
        return ErrorResult<UserRole>(failure);
      case Success<User>(:final data):
        return _authorizeRole(data, expectedRole);
    }
  }

  /// Creates a normal user account (administrator accounts are provisioned
  /// server-side and cannot be self-registered).
  Future<Result<UserRole>> signUp({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final emailError = Validators.email(email);
    if (emailError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: emailError));
    }
    final passwordError = Validators.password(password);
    if (passwordError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: passwordError));
    }

    if (!_firebaseService.isInitialized) {
      await _roleController.setRole(UserRole.user);
      _notify();
      return const Success<UserRole>(UserRole.user);
    }

    final signUpResult = await _authService.signUpWithEmailAndPassword(
      email: email,
      password: password,
      displayName: displayName,
    );
    switch (signUpResult) {
      case ErrorResult<User>(:final failure):
        return ErrorResult<UserRole>(failure);
      case Success<User>(:final data):
        final profileResult = await _firebaseService.firestore.setDocument(
          collection: FirestoreCollections.users,
          docId: data.uid,
          data: <String, dynamic>{
            'displayName': displayName?.trim() ?? '',
            'email': email.trim(),
            'role': UserRole.user.name,
          },
        );
        if (profileResult case ErrorResult<void>(:final failure)) {
          logger.warning(
            'User profile creation failed: ${failure.message}',
            tag: 'AuthController',
          );
        }
        _user = data;
        await _roleController.setRole(UserRole.user);
        _notify();
        return const Success<UserRole>(UserRole.user);
    }
  }

  /// Sends a password reset email via Firebase Auth after validating [email].
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    final emailError = Validators.email(email);
    if (emailError != null) {
      return ErrorResult<void>(ValidationFailure(message: emailError));
    }

    if (!_firebaseService.isInitialized) {
      return const ErrorResult<void>(
        AuthFailure(
          message: 'Password reset requires Firebase to be configured. '
              'Run `flutterfire configure` to enable email resets.',
          code: 'firebase-not-configured',
        ),
      );
    }

    return _authService.sendPasswordResetEmail(email);
  }

  /// Signs out of Firebase and clears the persisted role.
  Future<void> signOut() async {
    if (_firebaseService.isInitialized) {
      await _authService.signOut();
    }
    _user = null;
    await _roleController.setRole(UserRole.user);
    _notify();
  }

  Future<Result<UserRole>> _authorizeRole(
    User user,
    UserRole expectedRole,
  ) async {
    final roleResult = await _authService.resolveRole(user);
    UserRole? resolvedRole;
    switch (roleResult) {
      case Success<UserRole>(:final data):
        resolvedRole = data;
      case ErrorResult<UserRole>(:final failure):
        await _authService.signOut();
        _user = null;
        _notify();
        return ErrorResult<UserRole>(failure);
    }

    if (expectedRole.isAdmin && resolvedRole != UserRole.admin) {
      await _authService.signOut();
      _user = null;
      _notify();
      return const ErrorResult<UserRole>(
        AuthFailure(
          message: 'This account does not have administrator access. '
              'Use the User Login or contact your administrator.',
          code: 'admin-access-denied',
        ),
      );
    }

    _user = user;
    await _roleController.setRole(expectedRole);
    _notify();
    return Success<UserRole>(expectedRole);
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _authSubscription?.cancel();
    super.dispose();
  }
}
