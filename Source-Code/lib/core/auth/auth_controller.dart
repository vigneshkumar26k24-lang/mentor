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
import 'package:mentorio/features/profile/data/models/user_profile_model.dart';

/// Coordinates Firebase Authentication for the separate User and Admin login
/// experiences, including persistent session restore, email verification,
/// password recovery, logout, and server-verified role checks.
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
  UserProfileModel? _userProfile;
  bool _initialized = false;
  bool _disposed = false;
  bool _emailVerificationSent = false;

  /// True in local development mode or when a Firebase Auth user is signed in.
  bool get isAuthenticated => !_firebaseService.isInitialized || _user != null;

  /// True only when a real Firebase Auth session is restored and active.
  bool get hasPersistedSession => _firebaseService.isInitialized && _user != null;

  bool get isFirebaseConfigured => _firebaseService.isInitialized;

  /// True when the user's email is verified or when running in local demo mode.
  bool get isEmailVerified =>
      !_firebaseService.isInitialized || (_user?.emailVerified ?? false);

  bool get emailVerificationSent => _emailVerificationSent;

  User? get currentUser => _user;

  /// Latest user profile registered or loaded for the active session.
  UserProfileModel? get currentProfile => _userProfile;

  /// Configures session persistence, restores any existing Firebase Auth
  /// session, re-verifies the user's role, and listens for auth state changes.
  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    if (!_firebaseService.isInitialized) {
      _notify();
      return;
    }

    await _authService.configurePersistence();

    _user = _authService.currentUser;
    if (_user != null) {
      final reloadResult = await _authService.reloadCurrentUser();
      if (reloadResult case Success<User?>(:final data)) {
        _user = data;
      }

      final activeUser = _user;
      if (activeUser != null) {
        final roleResult = await _authService.resolveRole(activeUser);
        if (roleResult case Success<UserRole>(:final data)) {
          await _roleController.setRole(data);
        } else if (roleResult case ErrorResult<UserRole>(:final failure)) {
          logger.warning(
            'Could not refresh role for persisted session: ${failure.message}',
            tag: 'AuthController',
          );
          await _roleController.setRole(UserRole.user);
        }
      }
    } else if (_roleController.isAdmin) {
      await _roleController.setRole(UserRole.user);
    }

    _authSubscription = _authService.authStateChanges.listen(
      (user) {
        if (_disposed) {
          return;
        }
        _user = user;
        if (user == null) {
          _userProfile = null;
          _emailVerificationSent = false;
          if (_roleController.isAdmin) {
            unawaited(_roleController.setRole(UserRole.user));
          }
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

  /// Creates a normal user account, saves the profile in Cloud Firestore,
  /// and sends a Firebase email verification message.
  ///
  /// Administrator accounts are provisioned server-side and cannot be created
  /// through client registration (`role: 'user'` and `isAdmin: false` are
  /// enforced both here and in `firestore.rules`).
  Future<Result<UserRole>> signUp({
    required String displayName,
    required String email,
    required String phone,
    required String password,
  }) async {
    final nameError = Validators.minLength(
      displayName,
      2,
      fieldName: 'Full name',
    );
    if (nameError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: nameError));
    }
    final emailError = Validators.email(email);
    if (emailError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: emailError));
    }
    final phoneError = Validators.phone(phone);
    if (phoneError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: phoneError));
    }
    final passwordError = Validators.password(password);
    if (passwordError != null) {
      return ErrorResult<UserRole>(ValidationFailure(message: passwordError));
    }

    final normalizedName = displayName.trim();
    final normalizedEmail = email.trim();
    final normalizedPhone = phone.trim();

    if (!_firebaseService.isInitialized) {
      _userProfile = UserProfileModel(
        id: 'local-user',
        name: normalizedName,
        email: normalizedEmail,
        phone: normalizedPhone,
        createdAt: DateTime.now(),
      );
      _emailVerificationSent = false;
      await _roleController.setRole(UserRole.user);
      _notify();
      return const Success<UserRole>(UserRole.user);
    }

    final signUpResult = await _authService.signUpWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
      displayName: normalizedName,
    );
    switch (signUpResult) {
      case ErrorResult<User>(:final failure):
        return ErrorResult<UserRole>(failure);
      case Success<User>(:final data):
        final profile = UserProfileModel(
          id: data.uid,
          name: normalizedName,
          email: normalizedEmail,
          phone: normalizedPhone,
          createdAt: DateTime.now(),
        );
        final profileResult = await _firebaseService.firestore.setDocument(
          collection: FirestoreCollections.users,
          docId: data.uid,
          merge: false,
          data: profile.toNewUserFirestoreJson(),
        );
        if (profileResult case ErrorResult<void>(:final failure)) {
          logger.error(
            'User profile creation failed: ${failure.message}',
            tag: 'AuthController',
          );
          await _authService.signOut();
          _user = null;
          _userProfile = null;
          _notify();
          return const ErrorResult<UserRole>(
            FirebaseFailure(
              message: 'Account could not be completed because your profile '
                  'could not be saved. Please try again.',
              code: 'profile-save-failed',
            ),
          );
        }

        // Send verification email automatically without failing account creation.
        final verifyResult = await _authService.sendEmailVerification(data);
        _emailVerificationSent = verifyResult.isSuccess;
        if (verifyResult case ErrorResult<void>(:final failure)) {
          logger.warning(
            'Initial verification email failed: ${failure.message}',
            tag: 'AuthController',
          );
        }

        _user = data;
        _userProfile = profile;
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

  /// Sends or resends a Firebase email verification link to the signed-in user.
  Future<Result<void>> sendEmailVerification() async {
    if (!_firebaseService.isInitialized) {
      return const ErrorResult<void>(
        AuthFailure(
          message: 'Email verification requires Firebase to be configured. '
              'Run `flutterfire configure` to enable verification emails.',
          code: 'firebase-not-configured',
        ),
      );
    }

    final result = await _authService.sendEmailVerification(_user);
    if (result.isSuccess) {
      _emailVerificationSent = true;
      _notify();
    }
    return result;
  }

  /// Reloads the current Firebase user and returns whether their email is now
  /// verified.
  Future<Result<bool>> refreshEmailVerification() async {
    if (!_firebaseService.isInitialized) {
      return const Success<bool>(true);
    }

    final reloadResult = await _authService.reloadCurrentUser();
    switch (reloadResult) {
      case ErrorResult<User?>(:final failure):
        return ErrorResult<bool>(failure);
      case Success<User?>(:final data):
        _user = data;
        _notify();
        return Success<bool>(data?.emailVerified ?? false);
    }
  }

  /// Signs out of Firebase, clears local session/role state, and returns a
  /// typed [Result] so the UI can show clear success or error messages.
  Future<Result<void>> signOut() async {
    if (_firebaseService.isInitialized) {
      final result = await _authService.signOut();
      if (result case ErrorResult<void>(:final failure)) {
        return ErrorResult<void>(failure);
      }
    }
    _user = null;
    _userProfile = null;
    _emailVerificationSent = false;
    await _roleController.setRole(UserRole.user);
    _notify();
    return const Success<void>(null);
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
