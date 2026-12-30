import 'package:flutter/foundation.dart';

/// Abstraction for structured application logging.
abstract interface class LoggerService {
  void debug(String message, {String? tag});
  void info(String message, {String? tag});
  void warning(String message, {String? tag});
  void error(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  });
}

/// Default logger that emits messages only in debug mode.
class AppLogger implements LoggerService {
  const AppLogger({this.enabled = kDebugMode});

  final bool enabled;

  @override
  void debug(String message, {String? tag}) {
    _log('DEBUG', message, tag: tag);
  }

  @override
  void info(String message, {String? tag}) {
    _log('INFO', message, tag: tag);
  }

  @override
  void warning(String message, {String? tag}) {
    _log('WARN', message, tag: tag);
  }

  @override
  void error(
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    _log('ERROR', message, tag: tag, error: error, stackTrace: stackTrace);
  }

  void _log(
    String level,
    String message, {
    String? tag,
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (!enabled) {
      return;
    }
    final prefix = tag != null ? '[$level][$tag]' : '[$level]';
    debugPrint('$prefix $message');
    if (error != null) {
      debugPrint('  Error: $error');
    }
    if (stackTrace != null) {
      debugPrint('  StackTrace: $stackTrace');
    }
  }
}
