import 'package:firebase_auth/firebase_auth.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';

/// Connects Firebase Authentication for Android and Web with typed [Result]s.
class FirebaseAuthService {
  FirebaseAuthService({
    required LoggerService logger,
    FirebaseAuth? auth,
  })  : _logger = logger,
        _authOverride = auth;

  final LoggerService _logger;
  final FirebaseAuth? _authOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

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
      'user-disabled' => 'This account has been disabled.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' =>
        'Invalid email or password.',
      'email-already-in-use' => 'An account already exists for that email.',
      'weak-password' => 'Choose a stronger password (at least 6 characters).',
      'too-many-requests' => 'Too many attempts. Please wait and try again.',
      'network-request-failed' =>
        'Network error. Check your internet connection.',
      _ => 'Authentication failed. Please try again.',
    };
  }
}
