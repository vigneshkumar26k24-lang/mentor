import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/notifications/data/datasources/notification_local_datasource.dart';
import 'package:mentorio/features/notifications/data/models/app_notification_model.dart';
import 'package:mentorio/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:mentorio/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

class _EmptyNotificationLocalDataSource
    implements NotificationLocalDataSource {
  const _EmptyNotificationLocalDataSource();

  @override
  Future<List<AppNotificationModel>> fetchNotifications() async {
    return <AppNotificationModel>[];
  }
}

NotificationsController _createController({bool seeded = true}) {
  final repository = NotificationRepositoryImpl(
    localDataSource: seeded
        ? const InMemoryNotificationLocalDataSource(
            simulatedDelay: Duration.zero,
          )
        : const _EmptyNotificationLocalDataSource(),
    logger: const AppLogger(enabled: false),
  );
  return NotificationsController(
    notificationRepository: repository,
    storage: InMemoryStorageService(),
  );
}

void main() {
  group('AppNotificationType & model', () {
    test('parses all five notification event types and aliases', () {
      expect(
        AppNotificationType.fromString('booking_request'),
        AppNotificationType.bookingRequest,
      );
      expect(
        AppNotificationType.fromString('meeting_approved'),
        AppNotificationType.meetingApproved,
      );
      expect(
        AppNotificationType.fromString('meeting_reminder'),
        AppNotificationType.meetingReminder,
      );
      expect(
        AppNotificationType.fromString('meeting_canceled'),
        AppNotificationType.meetingCancelled,
      );
      expect(
        AppNotificationType.fromString('task_deadline'),
        AppNotificationType.taskDeadline,
      );
      expect(
        AppNotificationType.fromString('unknown_value'),
        AppNotificationType.general,
      );
    });

    test('round-trips JSON and resolves target deep-link routes', () {
      final created = DateTime.utc(2026, 12, 30, 12, 0);
      final model = AppNotificationModel(
        id: 'n-10',
        userId: 'u-1',
        title: 'Meeting Approved',
        body: 'Your session is confirmed.',
        type: AppNotificationType.meetingApproved,
        createdAt: created,
        relatedSessionId: 's-1',
      );

      final parsed = AppNotificationModel.fromJson(model.toJson());
      expect(parsed.type, AppNotificationType.meetingApproved);
      expect(parsed.isRead, isFalse);
      expect(parsed.targetRoute, '/sessions/s-1');
      expect(parsed.createdAt, created);

      final taskAlert = AppNotification(
        id: 'n-11',
        userId: 'u-1',
        title: 'Task Deadline',
        body: 'Due tomorrow.',
        type: AppNotificationType.taskDeadline,
        createdAt: created,
        relatedSessionId: 's-2',
        relatedTaskId: 't-1',
      );
      expect(taskAlert.targetRoute, '/tasks?sessionId=s-2');
    });
  });

  group('NotificationsController', () {
    test('persists category preferences and suppresses disabled types',
        () async {
      final storage = InMemoryStorageService();
      final repo = NotificationRepositoryImpl(
        localDataSource: const _EmptyNotificationLocalDataSource(),
        logger: const AppLogger(enabled: false),
      );
      final controller = NotificationsController(
        notificationRepository: repo,
        storage: storage,
      );
      addTearDown(controller.dispose);

      await controller.updatePreferences(
        const NotificationPreferences(meetingReminders: false),
      );

      final suppressed = await controller.emitEventNotification(
        title: 'Reminder',
        body: 'Should be suppressed.',
        type: AppNotificationType.meetingReminder,
      );
      expect(suppressed, isNull);

      final allowed = await controller.emitEventNotification(
        title: 'Approved',
        body: 'Should be stored.',
        type: AppNotificationType.meetingApproved,
      );
      expect(allowed, isNotNull);

      // Verify preference persists across controller instances.
      final restored = NotificationsController(
        notificationRepository: repo,
        storage: storage,
      );
      addTearDown(restored.dispose);
      await restored.loadPreferences();
      expect(restored.preferences.meetingReminders, isFalse);
      expect(restored.preferences.meetingApprovals, isTrue);
    });

    test('deduplicates meeting reminders and task deadline alerts', () async {
      final controller = _createController(seeded: false);
      addTearDown(controller.dispose);
      await controller.loadNotifications();

      final now = DateTime(2026, 12, 30, 12, 0);
      final sessions = <MentorshipSession>[
        MentorshipSession(
          id: 's-soon',
          topic: 'Architecture Call',
          mentorName: 'Priya Nair',
          scheduledAt: now.add(const Duration(hours: 6)),
          durationMinutes: 45,
          status: SessionStatus.upcoming,
        ),
        MentorshipSession(
          id: 's-later',
          topic: 'Future Call',
          mentorName: 'Daniel Brooks',
          scheduledAt: now.add(const Duration(days: 5)),
          durationMinutes: 30,
          status: SessionStatus.upcoming,
        ),
      ];
      final tasks = <MentorshipTask>[
        MentorshipTask(
          id: 't-due',
          title: 'Send slides',
          dueDate: now.add(const Duration(hours: 10)),
          status: TaskStatus.pending,
        ),
        MentorshipTask(
          id: 't-done',
          title: 'Already finished',
          dueDate: now.subtract(const Duration(days: 1)),
          status: TaskStatus.completed,
        ),
      ];

      await controller.syncMeetingReminders(sessions, nowOverride: now);
      await controller.syncMeetingReminders(sessions, nowOverride: now);
      await controller.syncTaskDeadlineReminders(tasks, nowOverride: now);
      await controller.syncTaskDeadlineReminders(tasks, nowOverride: now);

      expect(controller.notifications, hasLength(2));
      expect(controller.unreadCount, 2);
    });

    test('handles read, mark-all-read, and delete lifecycle', () async {
      final controller = _createController();
      addTearDown(controller.dispose);
      await controller.loadNotifications();

      expect(controller.unreadCount, 3);
      await controller.markAsRead('n-1');
      expect(controller.unreadCount, 2);

      await controller.markAllAsRead();
      expect(controller.unreadCount, 0);

      final deleted = await controller.deleteNotification('n-5');
      expect(deleted, isA<Success<void>>());
      expect(controller.notifications, hasLength(4));
    });
  });

  testWidgets('NotificationsScreen filters categories and marks items read',
      (tester) async {
    final controller = _createController();
    addTearDown(controller.dispose);

    String? navigatedRoute;
    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          controller: controller,
          onBack: () {},
          onOpenRoute: (route) => navigatedRoute = route,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notification Centre'), findsOneWidget);
    expect(find.text('3 unread notification(s).'), findsOneWidget);
    expect(find.text('Booking Request Submitted'), findsOneWidget);

    await tester.tap(find.text('Approvals'));
    await tester.pumpAndSettle();
    expect(find.text('Meeting Approved'), findsOneWidget);
    expect(find.text('Booking Request Submitted'), findsNothing);

    await tester.tap(find.text('Meeting Approved'));
    await tester.pumpAndSettle();
    expect(navigatedRoute, '/sessions/s-1');
    expect(controller.unreadCount, 2);
  });
}
