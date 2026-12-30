import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Abstraction for local notification initialization, permissions, and display
/// of foreground FCM messages on Android.
abstract interface class NotificationService {
  Future<void> initialize();
  Future<bool> requestPermissions();
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  });
}

/// No-op implementation used on Web or in automated tests.
class NoOpNotificationService implements NotificationService {
  const NoOpNotificationService();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermissions() async => false;

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {}
}

/// Android local notifications implementation with timezone database support.
class LocalNotificationService implements NotificationService {
  LocalNotificationService({
    required LoggerService logger,
    FlutterLocalNotificationsPlugin? plugin,
  })  : _logger = logger,
        _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String _channelId = 'mentorio_notifications';
  static const String _channelName = 'Mentorio Updates';
  static const String _channelDescription =
      'Booking requests, meeting approvals, reminders, cancellations, and task deadlines.';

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

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    if (kIsWeb) {
      return;
    }
    if (!_initialized) {
      await initialize();
    }
    try {
      const androidDetails = AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      );
      const details = NotificationDetails(android: androidDetails);
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } on Exception catch (error, stackTrace) {
      _logger.error(
        'Failed to display local notification',
        tag: 'NotificationService',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}
