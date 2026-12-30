import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/firebase_options.dart';

/// Top-level background message handler required by `firebase_messaging`.
/// Register in `main()` via `FirebaseMessaging.onBackgroundMessage(...)`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Keep lightweight; heavy UI work cannot run in a background isolate.
  debugPrint(
    '[FCM Background] messageId=${message.messageId}, '
    'title=${message.notification?.title}',
  );
}

/// Connects Firebase Cloud Messaging (FCM) across Android and Web.
class FirebaseMessagingService {
  FirebaseMessagingService({
    required LoggerService logger,
    FirebaseMessaging? messaging,
  })  : _logger = logger,
        _messagingOverride = messaging;

  final LoggerService _logger;
  final FirebaseMessaging? _messagingOverride;

  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  StreamSubscription<String>? _tokenRefreshSub;

  FirebaseMessaging get _messaging =>
      _messagingOverride ?? FirebaseMessaging.instance;

  /// Requests permission, fetches the device/browser token, and wires streams.
  Future<String?> initialize({
    String? webVapidKey,
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(RemoteMessage message)? onMessageOpenedApp,
    void Function(String token)? onTokenRefresh,
  }) async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _logger.info(
        'FCM authorization status: ${settings.authorizationStatus.name}',
        tag: 'FirebaseMessagingService',
      );

      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        return null;
      }

      if (onForegroundMessage != null) {
        await _foregroundSub?.cancel();
        _foregroundSub =
            FirebaseMessaging.onMessage.listen(onForegroundMessage);
      }

      if (onMessageOpenedApp != null) {
        await _openedAppSub?.cancel();
        _openedAppSub =
            FirebaseMessaging.onMessageOpenedApp.listen(onMessageOpenedApp);
      }

      if (onTokenRefresh != null) {
        await _tokenRefreshSub?.cancel();
        _tokenRefreshSub = _messaging.onTokenRefresh.listen(onTokenRefresh);
      }

      final resolvedVapidKey = webVapidKey ??
          (DefaultFirebaseOptions.webVapidKey.isNotEmpty
              ? DefaultFirebaseOptions.webVapidKey
              : null);

      final token = await _messaging.getToken(
        vapidKey: kIsWeb ? resolvedVapidKey : null,
      );
      _logger.debug(
        'FCM token acquired (${token != null ? 'present' : 'null'}).',
        tag: 'FirebaseMessagingService',
      );
      return token;
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Failed to initialize Firebase Cloud Messaging',
        tag: 'FirebaseMessagingService',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Subscribes to an FCM topic (Android only; unsupported on Web SDK).
  Future<void> subscribeToTopic(String topic) async {
    if (kIsWeb) {
      _logger.debug(
        'Skipping FCM topic subscription "$topic" on Web (unsupported).',
        tag: 'FirebaseMessagingService',
      );
      return;
    }
    await _messaging.subscribeToTopic(topic);
  }

  /// Unsubscribes from an FCM topic (Android only; unsupported on Web SDK).
  Future<void> unsubscribeFromTopic(String topic) async {
    if (kIsWeb) {
      return;
    }
    await _messaging.unsubscribeFromTopic(topic);
  }

  Future<RemoteMessage?> getInitialMessage() {
    return _messaging.getInitialMessage();
  }

  Future<void> dispose() async {
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
    await _tokenRefreshSub?.cancel();
  }
}
