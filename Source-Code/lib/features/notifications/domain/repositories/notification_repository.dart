import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';

abstract interface class NotificationRepository {
  Future<Result<List<AppNotification>>> getNotifications({
    required String userId,
  });

  /// Streams live notifications for [userId] (empty stream when unsupported).
  Stream<List<AppNotification>> watchNotifications({required String userId});

  Future<Result<AppNotification>> createNotification(
    AppNotification notification,
  );

  Future<Result<void>> markAsRead({
    required String userId,
    required String notificationId,
  });

  Future<Result<void>> markAllAsRead({required String userId});

  Future<Result<void>> deleteNotification({
    required String userId,
    required String notificationId,
  });

  /// Persists the device/browser FCM token for push delivery.
  Future<Result<void>> saveFcmToken({
    required String userId,
    required String token,
    required String platform,
  });
}
