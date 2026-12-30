import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/notifications/data/datasources/notification_local_datasource.dart';
import 'package:mentorio/features/notifications/data/models/app_notification_model.dart';
import 'package:mentorio/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

class _EmptyNotifications implements NotificationLocalDataSource {
  const _EmptyNotifications();

  @override
  Future<List<AppNotificationModel>> fetchNotifications() async =>
      <AppNotificationModel>[];
}

void main() {
  test('AdminController computes stats, manages users, notifies on meetings, and exports CSV',
      () async {
    final notificationRepo = NotificationRepositoryImpl(
      localDataSource: const _EmptyNotifications(),
      logger: const AppLogger(enabled: false),
    );
    final notificationsController = NotificationsController(
      notificationRepository: notificationRepo,
      storage: InMemoryStorageService(),
    );
    final adminController = AdminController(
      notificationsController: notificationsController,
    );
    addTearDown(notificationsController.dispose);
    addTearDown(adminController.dispose);

    final mentors = <Mentor>[
      const Mentor(
        id: 'm-1',
        name: 'Priya Nair',
        role: 'Staff Flutter Engineer',
        company: 'CloudScale',
        skills: <String>['Flutter'],
        rating: 4.9,
        sessionsCompleted: 64,
        isAvailable: true,
        experienceYears: 9,
      ),
    ];
    final sessions = <MentorshipSession>[
      MentorshipSession(
        id: 's-1',
        mentorId: 'm-1',
        menteeId: 'u-1',
        topic: 'Architecture Review',
        mentorName: 'Priya Nair',
        scheduledAt: DateTime.utc(2027, 1, 10, 14, 0),
        durationMinutes: 45,
        status: SessionStatus.requested,
        purpose: 'Review module structure',
      ),
      MentorshipSession(
        id: 's-2',
        mentorId: 'm-1',
        menteeId: 'u-1',
        topic: 'Career Check-In',
        mentorName: 'Priya Nair',
        scheduledAt: DateTime.utc(2026, 12, 20, 10, 0),
        durationMinutes: 30,
        status: SessionStatus.completed,
      ),
    ];

    final stats = adminController.computeStats(
      fallbackMentors: mentors,
      fallbackSessions: sessions,
    );
    expect(stats.totalUsers, 5);
    expect(stats.totalMentors, 1);
    expect(stats.totalMeetings, 2);
    expect(stats.pendingRequests, 1);
    expect(stats.completedSessions, 1);

    await adminController.setUserActive('u-1', false);
    expect(
      adminController.users.firstWhere((u) => u.id == 'u-1').isActive,
      isFalse,
    );

    await adminController.setUserRole('u-1', 'mentor');
    expect(
      adminController.users.firstWhere((u) => u.id == 'u-1').role,
      'mentor',
    );

    await adminController.approveMeeting(sessions.first);
    expect(notificationsController.notifications, hasLength(1));
    expect(
      notificationsController.notifications!.first.type,
      AppNotificationType.meetingApproved,
    );

    final meetingsCsv = adminController.buildMeetingsCsvReport(sessions);
    expect(meetingsCsv, contains('Session ID,Topic,Mentor'));
    expect(meetingsCsv, contains('Architecture Review'));

    final mentorsCsv = adminController.buildMentorsCsvReport(mentors);
    expect(mentorsCsv, contains('Mentor ID,Name,Role'));
    expect(mentorsCsv, contains('Priya Nair'));
  });
}
