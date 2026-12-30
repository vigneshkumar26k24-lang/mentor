import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:mentorio/core/services/firebase/firebase_auth_service.dart';
import 'package:mentorio/core/services/firebase/firebase_messaging_service.dart';
import 'package:mentorio/core/services/firebase/firebase_storage_service.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/logger_service.dart';

/// Unified Firebase facade coordinating Core, Auth, Firestore, Storage,
/// and Cloud Messaging initialization for Android and Web.
class FirebaseService {
  FirebaseService({
    required LoggerService logger,
    FirebaseAuthService? authService,
    FirestoreService? firestoreService,
    FirebaseStorageService? storageService,
    FirebaseMessagingService? messagingService,
  })  : _logger = logger,
        auth = authService ?? FirebaseAuthService(logger: logger),
        firestore = firestoreService ?? FirestoreService(logger: logger),
        storage = storageService ?? FirebaseStorageService(logger: logger),
        messaging =
            messagingService ?? FirebaseMessagingService(logger: logger);

  final LoggerService _logger;
  final FirebaseAuthService auth;
  final FirestoreService firestore;
  final FirebaseStorageService storage;
  final FirebaseMessagingService messaging;

  bool _isInitialized = false;
  String? _fcmToken;

  bool get isInitialized => _isInitialized;
  String? get fcmToken => _fcmToken;

  Future<bool> initialize({
    FirebaseOptions? options,
    String? webVapidKey,
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(RemoteMessage message)? onMessageOpenedApp,
    void Function(String token)? onTokenRefresh,
  }) async {
    if (_isInitialized) {
      return true;
    }

    if (Firebase.apps.isNotEmpty) {
      _isInitialized = true;
      firestore.configureSettings();
      return true;
    }

    if (options == null) {
      _logger.info(
        'FirebaseOptions not provided yet. Run `flutterfire configure` or '
        'pass --dart-define values to connect Firebase.',
        tag: 'FirebaseService',
      );
      return false;
    }

    try {
      await Firebase.initializeApp(options: options);
      _isInitialized = true;

      firestore.configureSettings();

      if (!kIsWeb) {
        FirebaseMessaging.onBackgroundMessage(
          firebaseMessagingBackgroundHandler,
        );
      }

      _fcmToken = await messaging.initialize(
        webVapidKey: webVapidKey,
        onForegroundMessage: onForegroundMessage,
        onMessageOpenedApp: onMessageOpenedApp,
        onTokenRefresh: (token) {
          _fcmToken = token;
          onTokenRefresh?.call(token);
        },
      );

      _logger.info(
        'Firebase (Auth, Firestore, Storage, FCM) initialized successfully.',
        tag: 'FirebaseService',
      );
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

  Future<void> dispose() {
    return messaging.dispose();
  }
}
