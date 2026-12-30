import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/logger_service.dart';

/// Connects Firebase Authentication for Android and Web with typed [Result]s.
///
/// Administrator privileges are resolved from trusted server-side sources:
/// Firebase Auth custom claims (`admin: true` or `role: 'admin'`) first, then
/// the signed-in user's `users/{uid}` Firestore profile document.
class FirebaseAuthService {
  FirebaseAuthService({
    required LoggerService logger,
    FirebaseAuth? auth,
    FirestoreService? firestore,
  })  : _logger = logger,
        _authOverride = auth,
        _firestore = firestore ?? FirestoreService(logger: logger);

  final LoggerService _logger;
  final FirebaseAuth? _authOverride;
  final FirestoreService _firestore;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Configures persistent local authentication sessions on Web.
  /// Android already persists Firebase Auth sessions natively across restarts.
  Future<void> configurePersistence() async {
    if (!kIsWeb) {
      return;
    }
    try {
      await _auth.setPersistence(Persistence.LOCAL);
      _logger.debug(
        'Firebase Auth Web persistence set to LOCAL.',
        tag: 'FirebaseAuthService',
      );
    } on Exception catch (error, stackTrace) {
      _logger.warning(
        'Could not set Web auth persistence: $error',
        tag: 'FirebaseAuthService',
      );
      _logger.debug(stackTrace.toString(), tag: 'FirebaseAuthService');
    }
  }

  /// Sends a verification email to [user] (or the currently signed-in user).
  Future<Result<void>> sendEmailVerification([User? user]) async {
    final target = user ?? _auth.currentUser;
    if (target == null) {
      return const ErrorResult<void>(
        AuthFailure(
          message: 'Please sign in before requesting a verification email.',
          code: 'no-current-user',
        ),
      );
    }

    try {
      await target.sendEmailVerification();
      return const Success<void>(null);
    } on FirebaseAuthException catch (error, stackTrace) {
      _logger.warning(
        'Email verification send failed: ${error.code}',
        tag: 'FirebaseAuthService',
      );
      _logger.debug(stackTrace.toString(), tag: 'FirebaseAuthService');
      return ErrorResult<void>(
        AuthFailure(
          message: _mapAuthErrorMessage(error.code),
          code: error.code,
        ),
      );
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Unexpected email verification error',
        tag: 'FirebaseAuthService',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(
        AuthFailure(
          message: 'Unable to send verification email. Please try again.',
        ),
      );
    }
  }

  /// Reloads the currently signed-in user from Firebase servers so fields such
  /// as `emailVerified` reflect the latest state.
  Future<Result<User?>> reloadCurrentUser() async {
    final user = _auth.currentUser;
    if (user == null) {
      return const Success<User?>(null);
    }
    try {
      await user.reload();
      return Success<User?>(_auth.currentUser);
    } on FirebaseAuthException catch (error, stackTrace) {
      _logger.warning(
        'User reload failed: ${error.code}',
        tag: 'FirebaseAuthService',
      );
      _logger.debug(stackTrace.toString(), tag: 'FirebaseAuthService');
      return ErrorResult<User?>(
        AuthFailure(
          message: _mapAuthErrorMessage(error.code),
          code: error.code,
        ),
      );
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Unexpected user reload error',
        tag: 'FirebaseAuthService',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<User?>(
        AuthFailure(message: 'Unable to refresh your account status.'),
      );
    }
  }

  Future<Result<User>> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        return const ErrorResult<User>(
          AuthFailure(message: 'Sign-in succeeded but no user was returned.'),
        );
      }
      return Success<User>(user);
    } on FirebaseAuthException catch (error, stackTrace) {
      return _handleAuthException(error, stackTrace);
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Unexpected sign-in error',
        tag: 'FirebaseAuthService',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<User>(
        AuthFailure(message: 'Unable to sign in. Please try again.'),
      );
    }
  }

  Future<Result<User>> signUpWithEmailAndPassword({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        return const ErrorResult<User>(
          AuthFailure(message: 'Account created but no user was returned.'),
        );
      }
      if (displayName != null && displayName.trim().isNotEmpty) {
        await user.updateDisplayName(displayName.trim());
      }
      return Success<User>(user);
    } on FirebaseAuthException catch (error, stackTrace) {
      return _handleAuthException(error, stackTrace);
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Unexpected sign-up error',
        tag: 'FirebaseAuthService',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<User>(
        AuthFailure(message: 'Unable to create account. Please try again.'),
      );
    }
  }

  /// Resolves the server-trusted [UserRole] for an authenticated [user].
  ///
  /// Custom claims take precedence over Firestore so role changes issued by a
  /// trusted server take effect after the next token refresh. A failed lookup
  /// returns an error instead of silently downgrading or granting admin access.
  Future<Result<UserRole>> resolveRole(User user) async {
    try {
      final tokenResult = await user.getIdTokenResult(true);
      final claims = tokenResult.claims;
      if (claims['admin'] == true || claims['role'] == 'admin') {
        return const Success<UserRole>(UserRole.admin);
      }

      final profileResult = await _firestore.getDocument(
        collection: FirestoreCollections.users,
        docId: user.uid,
      );
      Map<String, dynamic>? profile;
      switch (profileResult) {
        case Success<Map<String, dynamic>?>(:final data):
          profile = data;
        case ErrorResult<Map<String, dynamic>?>(:final failure):
          return ErrorResult<UserRole>(failure);
      }

      if (profile?['role'] == 'admin' || profile?['isAdmin'] == true) {
        return const Success<UserRole>(UserRole.admin);
      }
      return const Success<UserRole>(UserRole.user);
    } on FirebaseAuthException catch (error, stackTrace) {
      _logger.warning(
        'Role resolution failed (${error.code}): ${error.message}',
        tag: 'FirebaseAuthService',
      );
      _logger.debug(stackTrace.toString(), tag: 'FirebaseAuthService');
      return ErrorResult<UserRole>(
        AuthFailure(
          message: _mapAuthErrorMessage(error.code),
          code: error.code,
        ),
      );
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Unable to resolve user role',
        tag: 'FirebaseAuthService',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<UserRole>(
        AuthFailure(
          message: 'Unable to verify your account permissions. Please try again.',
          code: 'role-resolution-failed',
        ),
      );
    }
  }

  Future<Result<void>> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return const Success<void>(null);
    } on FirebaseAuthException catch (error, stackTrace) {
      _logger.warning(
        'Password reset failed: ${error.code}',
        tag: 'FirebaseAuthService',
      );
      _logger.debug(stackTrace.toString(), tag: 'FirebaseAuthService');
      return ErrorResult<void>(
        AuthFailure(
          message: _mapAuthErrorMessage(error.code),
          code: error.code,
        ),
      );
    }
  }

  Future<Result<void>> signOut() async {
    try {
      await _auth.signOut();
      return const Success<void>(null);
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Sign-out failed',
        tag: 'FirebaseAuthService',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(
        AuthFailure(message: 'Unable to sign out right now.'),
      );
    }
  }

  ErrorResult<User> _handleAuthException(
    FirebaseAuthException error,
    StackTrace stackTrace,
  ) {
    _logger.warning(
      'FirebaseAuthException (${error.code}): ${error.message}',
      tag: 'FirebaseAuthService',
    );
    _logger.debug(stackTrace.toString(), tag: 'FirebaseAuthService');
    return ErrorResult<User>(
      AuthFailure(
        message: _mapAuthErrorMessage(error.code),
        code: error.code,
      ),
    );
  }

  static String mapAuthErrorCode(String code) => _mapAuthErrorMessage(code);

  static String _mapAuthErrorMessage(String code) {
    return switch (code) {
      'invalid-email' => 'Enter a valid email address.',
      'user-disabled' =>
        'This account has been disabled. Contact your administrator.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Invalid email or password.',
      'email-already-in-use' => 'An account already exists for that email.',
      'weak-password' => 'Choose a stronger password (at least 6 characters).',
      'too-many-requests' =>
        'Too many attempts. Please wait a moment and try again.',
      'network-request-failed' =>
        'Network error. Check your internet connection.',
      'operation-not-allowed' =>
        'Email and password sign-in is not enabled for this app.',
      'requires-recent-login' =>
        'For your security, please sign in again to continue.',
      'account-exists-with-different-credential' =>
        'This email is already registered with another sign-in method.',
      'web-context-cancelled' => 'Sign-in was cancelled. Please try again.',
      'user-token-expired' || 'invalid-user-token' =>
        'Your session has expired. Please sign in again.',
      'expired-action-code' =>
        'This link has expired. Please request a new email.',
      'invalid-action-code' =>
        'This link is invalid or has already been used.',
      'missing-email' => 'Enter your email address to continue.',
      'app-not-authorized' =>
        'This app is not authorized to use Firebase Authentication.',
      'admin-restricted-operation' =>
        'This operation is restricted. Contact your administrator.',
      'role-resolution-failed' =>
        'Unable to verify your account permissions. Please try again.',
      'admin-access-denied' =>
        'This account does not have administrator access.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}
