import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/features/notifications/data/models/app_notification_model.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';

abstract interface class NotificationLocalDataSource {
  Future<List<AppNotificationModel>> fetchNotifications();
}

class InMemoryNotificationLocalDataSource
    implements NotificationLocalDataSource {
  const InMemoryNotificationLocalDataSource({
    this.simulatedDelay = AppConstants.simulatedLatency,
  });

  final Duration simulatedDelay;

  @override
  Future<List<AppNotificationModel>> fetchNotifications() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final now = DateTime.now();
    return <AppNotificationModel>[
      AppNotificationModel(
        id: 'n-1',
        userId: 'demo-user',
        title: 'Booking Request Submitted',
        body:
            'Your request for "PostgreSQL Schema Tuning" with Arjun Patel is awaiting approval.',
        type: AppNotificationType.bookingRequest,
        createdAt: now.subtract(const Duration(minutes: 25)),
        isRead: false,
        relatedSessionId: 's-4',
      ),
      AppNotificationModel(
        id: 'n-2',
        userId: 'demo-user',
        title: 'Meeting Approved',
        body:
            'Priya Nair approved "Clean Architecture Review". Join link and agenda are ready.',
        type: AppNotificationType.meetingApproved,
        createdAt: now.subtract(const Duration(hours: 2)),
        isRead: false,
        relatedSessionId: 's-1',
      ),
      AppNotificationModel(
        id: 'n-3',
        userId: 'demo-user',
        title: 'Upcoming Meeting Reminder',
        body:
            '"Clean Architecture Review" with Priya Nair starts tomorrow at 2:00 PM.',
        type: AppNotificationType.meetingReminder,
        createdAt: now.subtract(const Duration(hours: 5)),
        isRead: false,
        relatedSessionId: 's-1',
      ),
      AppNotificationModel(
        id: 'n-4',
        userId: 'demo-user',
        title: 'Task Deadline Approaching',
        body:
            '"Prepare architecture questions for Priya Nair" (High Priority) is due tomorrow.',
        type: AppNotificationType.taskDeadline,
        createdAt: now.subtract(const Duration(hours: 8)),
        isRead: true,
        relatedSessionId: 's-1',
        relatedTaskId: 't-1',
      ),
      AppNotificationModel(
        id: 'n-5',
        userId: 'demo-user',
        title: 'Meeting Cancelled',
        body:
            '"State Management Debugging" with Priya Nair was cancelled and the time slot was released.',
        type: AppNotificationType.meetingCancelled,
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
        relatedSessionId: 's-5',
      ),
    ];
  }
}
