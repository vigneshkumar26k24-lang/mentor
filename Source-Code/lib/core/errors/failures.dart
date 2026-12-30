/// Base sealed hierarchy for domain-level failures.
sealed class Failure {
  const Failure({
    required this.message,
    this.code,
  });

  final String message;
  final String? code;

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

final class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'Unable to reach the server. Check your connection.',
    super.code = 'network_error',
  });
}

final class CacheFailure extends Failure {
  const CacheFailure({
    super.message = 'Unable to access local data storage.',
    super.code = 'cache_error',
  });
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure({
    super.message = 'The requested resource was not found.',
    super.code = 'not_found',
  });
}

final class ValidationFailure extends Failure {
  const ValidationFailure({
    required super.message,
    super.code = 'validation_error',
  });
}

final class ConflictFailure extends Failure {
  const ConflictFailure({
    super.message =
        'This time slot is already booked. Please choose another time.',
    super.code = 'slot_conflict',
  });
}

final class AuthFailure extends Failure {
  const AuthFailure({
    required super.message,
    super.code = 'auth_error',
  });
}

final class FirebaseFailure extends Failure {
  const FirebaseFailure({
    required super.message,
    super.code = 'firebase_error',
  });
}

final class UnexpectedFailure extends Failure {
  const UnexpectedFailure({
    super.message = 'Something went wrong. Please try again.',
    super.code = 'unexpected_error',
  });
}
