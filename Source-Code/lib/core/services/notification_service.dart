import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Abstraction for local notification initialization and permissions.
abstract interface class NotificationService {
  Future<void> initialize();
  Future<bool> requestPermissions();
}

/// No-op implementation used on Web or in automated tests.
class NoOpNotificationService implements NotificationService {
  const NoOpNotificationService();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => false;
}

/// Android local notifications implementation with timezone database support.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({
    required LoggerService logger,
    FlutterLocalNotificationsPlugin? plugin,
  })  : _logger = logger,
        _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final LoggerService _logger;
  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  @override
  Future<void> initialize() async {
    if (_initialized || kIsWeb) {
      return;
    }

    try {
      tz_data.initializeTimeZones();
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

      const androidSettings = AndroidInitializationSettings(
        '@drawable/ic_launcher',
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          _logger.debug(
            'Notification tapped: payload=${response.payload}',
            tag: 'NotificationService',
          );
        },
      );
      _initialized = true;
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Failed to initialize local notifications',
        tag: 'NotificationService',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<bool> requestPermissions() async {
    if (kIsWeb) {
      return false;
    }
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    final granted = await androidPlugin?.requestNotificationsPermission();
    return granted ?? false;
  }
}
