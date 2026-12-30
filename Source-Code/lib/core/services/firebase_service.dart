import 'package:firebase_core/firebase_core.dart';
import 'package:mentorio/core/services/logger_service.dart';

/// Safe Firebase bootstrap wrapper.
///
/// Once you run `flutterfire configure` to generate `lib/firebase_options.dart`,
/// pass `DefaultFirebaseOptions.currentPlatform` to [initialize].
class FirebaseService {
  FirebaseService({required LoggerService logger}) : _logger = logger;

  final LoggerService _logger;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  Future<bool> initialize({FirebaseOptions? options}) async {
    if (_isInitialized) {
      return true;
    }

    if (Firebase.apps.isNotEmpty) {
      _isInitialized = true;
      return true;
    }

    if (options == null) {
      _logger.info(
        'FirebaseOptions not provided yet. Run `flutterfire configure` and '
        'pass DefaultFirebaseOptions.currentPlatform to enable Firebase.',
        tag: 'FirebaseService',
      );
      return false;
    }

    try {
      await Firebase.initializeApp(options: options);
      _isInitialized = true;
      _logger.info('Firebase initialized successfully.', tag: 'FirebaseService');
      return true;
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Failed to initialize Firebase',
        tag: 'FirebaseService',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
