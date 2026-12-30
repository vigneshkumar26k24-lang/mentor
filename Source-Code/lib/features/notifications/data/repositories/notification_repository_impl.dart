import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/notifications/data/datasources/notification_local_datasource.dart';
import 'package:mentorio/features/notifications/data/models/app_notification_model.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/domain/repositories/notification_repository.dart';

/// In-memory fallback repository for demo mode and automated tests.
class NotificationRepositoryImpl implements NotificationRepository {
  NotificationRepositoryImpl({
    required this.localDataSource,
    required this.logger,
  });

  final NotificationLocalDataSource localDataSource;
  final LoggerService logger;

  Map<String, AppNotificationModel>? _notifications;
  int _nextId = 1;

  Future<Map<String, AppNotificationModel>> _ensureLoaded() async {
    final existing = _notifications;
    if (existing != null) {
      return existing;
    }
    final seeded = await localDataSource.fetchNotifications();
    final map = <String, AppNotificationModel>{
      for (final item in seeded) item.id: item,
    };
    _notifications = map;
    return map;
  }

  List<AppNotification> _sorted(Iterable<AppNotification> items) {
    return List<AppNotification>.from(items)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<Result<List<AppNotification>>> getNotifications({
    required String userId,
  }) async {
    try {
      final items = await _ensureLoaded();
      return Success<List<AppNotification>>(_sorted(items.values));
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to load notifications',
        tag: 'NotificationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<List<AppNotification>>(CacheFailure());
    }
  }

  @override
  Stream<List<AppNotification>> watchNotifications({required String userId}) {
    return const Stream<List<AppNotification>>.empty();
  }

  @override
  Future<Result<AppNotification>> createNotification(
    AppNotification notification,
  ) async {
    try {
      final items = await _ensureLoaded();
      final resolvedId = notification.id.trim().isEmpty
          ? 'n-${DateTime.now().millisecondsSinceEpoch}-${_nextId++}'
          : notification.id.trim();
      final model = AppNotificationModel.fromEntity(
        notification.copyWith(id: resolvedId),
      );
      items[resolvedId] = model;
      return Success<AppNotification>(model);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to save notification',
        tag: 'NotificationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<AppNotification>(CacheFailure());
    }
  }

  @override
  Future<Result<void>> markAsRead({
    required String userId,
    required String notificationId,
  }) async {
    try {
      final items = await _ensureLoaded();
      final existing = items[notificationId];
      if (existing != null && !existing.isRead) {
        items[notificationId] = AppNotificationModel.fromEntity(
          existing.copyWith(isRead: true),
        );
      }
      return const Success<void>(null);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to mark notification as read',
        tag: 'NotificationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(CacheFailure());
    }
  }

  @override
  Future<Result<void>> markAllAsRead({required String userId}) async {
    try {
      final items = await _ensureLoaded();
      for (final entry in items.entries.toList()) {
        if (!entry.value.isRead) {
          items[entry.key] = AppNotificationModel.fromEntity(
            entry.value.copyWith(isRead: true),
          );
        }
      }
      return const Success<void>(null);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to mark all notifications as read',
        tag: 'NotificationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(CacheFailure());
    }
  }

  @override
  Future<Result<void>> deleteNotification({
    required String userId,
    required String notificationId,
  }) async {
    try {
      final items = await _ensureLoaded();
      items.remove(notificationId);
      return const Success<void>(null);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to delete notification',
        tag: 'NotificationRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(CacheFailure());
    }
  }

  @override
  Future<Result<void>> saveFcmToken({
    required String userId,
    required String token,
    required String platform,
  }) async {
    return const Success<void>(null);
  }
}
