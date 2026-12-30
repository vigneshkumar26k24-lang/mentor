import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/notification_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/notifications/data/models/app_notification_model.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/domain/repositories/notification_repository.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

/// State controller powering the in-app Notification Centre, Firebase Cloud
/// Messaging (FCM) ingestion, device token registration, per-category
/// preferences, and deduplicated meeting/task reminders.
class NotificationsController extends ChangeNotifier {
  NotificationsController({
    required NotificationRepository notificationRepository,
    required StorageService storage,
    NotificationService notificationService = const NoOpNotificationService(),
    AuthController? authController,
    LoggerService logger = const AppLogger(enabled: false),
  })  : _repository = notificationRepository,
        _storage = storage,
        _notificationService = notificationService,
        _authController = authController,
        _logger = logger;

  static const String _preferencesKey = 'notification_preferences_v1';

  final NotificationRepository _repository;
  final StorageService _storage;
  final NotificationService _notificationService;
  final AuthController? _authController;
  final LoggerService _logger;

  List<AppNotification>? _notifications;
  AppNotificationType? _typeFilter;
  bool _unreadOnly = false;
  NotificationPreferences _preferences = const NotificationPreferences();
  String? _fcmToken;
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  StreamSubscription<List<AppNotification>>? _liveSub;
  String? _subscribedUserId;

  List<AppNotification>? get notifications => _notifications;
  AppNotificationType? get typeFilter => _typeFilter;
  bool get unreadOnly => _unreadOnly;
  NotificationPreferences get preferences => _preferences;
  String? get fcmToken => _fcmToken;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String get _defaultUserId => _authController?.currentUser?.uid ?? 'demo-user';

  bool get _canUseLiveStream =>
      (_authController?.isFirebaseConfigured ?? false) &&
      _authController?.currentUser != null;

  int get unreadCount =>
      _notifications?.where((item) => !item.isRead).length ?? 0;

  List<AppNotification>? get filteredNotifications {
    final source = _notifications;
    if (source == null) {
      return null;
    }
    return source.where((item) {
      if (_unreadOnly && item.isRead) {
        return false;
      }
      if (_typeFilter != null && item.type != _typeFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  void setTypeFilter(AppNotificationType? type) {
    if (_typeFilter == type) {
      return;
    }
    _typeFilter = type;
    _notify();
  }

  void setUnreadOnly(bool value) {
    if (_unreadOnly == value) {
      return;
    }
    _unreadOnly = value;
    _notify();
  }

  void clearFilters() {
    _typeFilter = null;
    _unreadOnly = false;
    _notify();
  }

  Future<void> loadPreferences() async {
    try {
      final raw = await _storage.readString(_preferencesKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _preferences = NotificationPreferences.fromJson(decoded);
          _notify();
        }
      }
    } on Exception catch (error) {
      _logger.warning(
        'Failed to restore notification preferences: $error',
        tag: 'NotificationsController',
      );
    }
  }

  Future<void> updatePreferences(NotificationPreferences next) async {
    _preferences = next;
    _notify();
    try {
      await _storage.writeString(
        _preferencesKey,
        jsonEncode(next.toJson()),
      );
    } on Exception catch (error) {
      _logger.warning(
        'Failed to persist notification preferences: $error',
        tag: 'NotificationsController',
      );
    }
  }

  Future<void> loadNotifications({String? userIdOverride}) async {
    final userId = userIdOverride ?? _defaultUserId;

    if (userIdOverride == null && _canUseLiveStream) {
      if (_subscribedUserId != userId || _liveSub == null) {
        await _startLiveStream(userId);
      }
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _notify();

    final result = await _repository.getNotifications(userId: userId);
    switch (result) {
      case Success<List<AppNotification>>(:final data):
        _notifications = data;
        _errorMessage = null;
      case ErrorResult<List<AppNotification>>(:final failure):
        _errorMessage = failure.message;
    }

    _isLoading = false;
    _notify();
  }

  Future<void> _startLiveStream(String userId) async {
    await _liveSub?.cancel();
    _subscribedUserId = userId;
    _isLoading = true;
    _errorMessage = null;
    _notify();

    final stream = _repository.watchNotifications(userId: userId);
    _liveSub = stream.listen(
      (items) {
        _notifications = items;
        _errorMessage = null;
        _isLoading = false;
        _notify();
      },
      onError: (Object error) {
        _logger.error(
          'Notification stream failed: $error',
          tag: 'NotificationsController',
        );
        _errorMessage = 'Unable to sync live notifications. Please retry.';
        _isLoading = false;
        _notify();
      },
    );
  }

  /// Stores the current device/browser FCM token under the signed-in user.
  Future<void> registerFcmToken(
    String? token, {
    String? userIdOverride,
  }) async {
    final trimmed = token?.trim() ?? '';
    if (trimmed.isEmpty) {
      return;
    }
    _fcmToken = trimmed;

    final userId = userIdOverride ?? _authController?.currentUser?.uid;
    if (userId == null || userId.isEmpty) {
      _notify();
      return;
    }

    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    await _repository.saveFcmToken(
      userId: userId,
      token: trimmed,
      platform: platform,
    );
    _notify();
  }

  /// Handles an incoming FCM [RemoteMessage] from either foreground delivery
  /// or notification tap, respecting user category preferences.
  Future<AppNotification?> handleRemoteMessage(
    RemoteMessage message, {
    bool displayLocal = false,
    String? userIdOverride,
  }) async {
    final userId = userIdOverride ?? _defaultUserId;
    final model = AppNotificationModel.fromRemoteMessage(
      message,
      userId: userId,
    );

    if (!_preferences.isEnabledFor(model.type)) {
      return null;
    }

    final result = await _repository.createNotification(model);
    if (result case Success<AppNotification>(:final data)) {
      _upsertLocalCache(data);
      if (displayLocal) {
        await _notificationService.showNotification(
          id: data.id.hashCode & 0x7fffffff,
          title: data.title,
          body: data.body,
          payload: data.targetRoute,
        );
      }
      return data;
    }
    return null;
  }

  /// Emits and persists a domain-triggered notification (booking request,
  /// meeting approval, reminder, cancellation, or task deadline) when enabled
  /// by user preferences.
  Future<AppNotification?> emitEventNotification({
    required String title,
    required String body,
    required AppNotificationType type,
    String? id,
    String? userIdOverride,
    String relatedSessionId = '',
    String relatedTaskId = '',
    String route = '',
    bool displayLocal = false,
  }) async {
    if (!_preferences.isEnabledFor(type)) {
      return null;
    }

    final userId = userIdOverride ?? _defaultUserId;
    final notification = AppNotification(
      id: id ?? '',
      userId: userId,
      title: title,
      body: body,
      type: type,
      createdAt: DateTime.now().toUtc(),
      isRead: false,
      relatedSessionId: relatedSessionId,
      relatedTaskId: relatedTaskId,
      route: route,
    );

    final result = await _repository.createNotification(notification);
    if (result case Success<AppNotification>(:final data)) {
      _upsertLocalCache(data);
      if (displayLocal) {
        await _notificationService.showNotification(
          id: data.id.hashCode & 0x7fffffff,
          title: data.title,
          body: data.body,
          payload: data.targetRoute,
        );
      }
      return data;
    }
    return null;
  }

  /// Creates deduplicated reminders for confirmed upcoming meetings starting
  /// within the next 24 hours.
  Future<void> syncMeetingReminders(
    List<MentorshipSession> sessions, {
    DateTime? nowOverride,
    String? userIdOverride,
  }) async {
    if (!_preferences.meetingReminders) {
      return;
    }
    final now = nowOverride ?? DateTime.now();
    final existingIds =
        _notifications?.map((item) => item.id).toSet() ?? <String>{};

    for (final session in sessions) {
      if (session.status != SessionStatus.upcoming) {
        continue;
      }
      final diff = session.scheduledAt.difference(now);
      if (diff.isNegative || diff > const Duration(hours: 24)) {
        continue;
      }
      final reminderId = 'reminder-session-${session.id}';
      if (existingIds.contains(reminderId)) {
        continue;
      }
      await emitEventNotification(
        id: reminderId,
        userIdOverride: userIdOverride,
        title: 'Upcoming Meeting Reminder',
        body:
            '"${session.topic}" with ${session.mentorName} is scheduled for ${DateFormatter.dateAndTime(session.scheduledAt)}.',
        type: AppNotificationType.meetingReminder,
        relatedSessionId: session.id,
      );
      existingIds.add(reminderId);
    }
  }

  /// Creates deduplicated deadline alerts for incomplete tasks that are overdue
  /// or due within the next 24 hours.
  Future<void> syncTaskDeadlineReminders(
    List<MentorshipTask> tasks, {
    DateTime? nowOverride,
    String? userIdOverride,
  }) async {
    if (!_preferences.taskDeadlines) {
      return;
    }
    final now = nowOverride ?? DateTime.now();
    final tomorrowEnd = DateTime(now.year, now.month, now.day + 1, 23, 59, 59);
    final existingIds =
        _notifications?.map((item) => item.id).toSet() ?? <String>{};

    for (final task in tasks) {
      if (task.status == TaskStatus.completed) {
        continue;
      }
      final overdue = task.isOverdue(nowOverride: now);
      final dueSoon = !task.dueDate.isAfter(tomorrowEnd);
      if (!overdue && !dueSoon) {
        continue;
      }
      final reminderId = 'deadline-task-${task.id}';
      if (existingIds.contains(reminderId)) {
        continue;
      }
      await emitEventNotification(
        id: reminderId,
        userIdOverride: userIdOverride,
        title: overdue ? 'Task Overdue' : 'Task Deadline Approaching',
        body: overdue
            ? '"${task.title}" was due ${DateFormatter.shortDate(task.dueDate)}.'
            : '"${task.title}" is due ${DateFormatter.shortDate(task.dueDate)}.',
        type: AppNotificationType.taskDeadline,
        relatedSessionId: task.sessionId,
        relatedTaskId: task.id,
      );
      existingIds.add(reminderId);
    }
  }

  Future<void> markAsRead(
    String notificationId, {
    String? userIdOverride,
  }) async {
    final userId = userIdOverride ?? _defaultUserId;
    final current = _notifications;
    if (current != null) {
      _notifications = current
          .map(
            (item) => item.id == notificationId
                ? item.copyWith(isRead: true)
                : item,
          )
          .toList();
      _notify();
    }

    await _repository.markAsRead(
      userId: userId,
      notificationId: notificationId,
    );
  }

  Future<void> markAllAsRead({String? userIdOverride}) async {
    final userId = userIdOverride ?? _defaultUserId;
    final current = _notifications;
    if (current != null) {
      _notifications =
          current.map((item) => item.copyWith(isRead: true)).toList();
      _notify();
    }

    await _repository.markAllAsRead(userId: userId);
  }

  Future<Result<void>> deleteNotification(
    String notificationId, {
    String? userIdOverride,
  }) async {
    final userId = userIdOverride ?? _defaultUserId;
    final result = await _repository.deleteNotification(
      userId: userId,
      notificationId: notificationId,
    );
    if (result is Success<void> && _notifications != null) {
      _notifications =
          _notifications!.where((item) => item.id != notificationId).toList();
      _notify();
    }
    return result;
  }

  void _upsertLocalCache(AppNotification notification) {
    final current = List<AppNotification>.from(
      _notifications ?? const <AppNotification>[],
    );
    final index = current.indexWhere((item) => item.id == notification.id);
    if (index >= 0) {
      current[index] = notification;
    } else {
      current.insert(0, notification);
    }
    current.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _notifications = current;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_liveSub?.cancel());
    super.dispose();
  }
}
