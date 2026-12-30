import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_repository_impl.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/data/repositories/session_repository_impl.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';

void main() {
  HomeController createController() {
    const logger = AppLogger(enabled: false);
    final mentorRepo = const MentorRepositoryImpl(
      localDataSource: InMemoryMentorLocalDataSource(
        simulatedDelay: Duration.zero,
      ),
      logger: logger,
    );
    final sessionRepo = const SessionRepositoryImpl(
      localDataSource: InMemorySessionLocalDataSource(
        simulatedDelay: Duration.zero,
      ),
      logger: logger,
    );
    return HomeController(
      getMentorsUseCase: GetMentorsUseCase(mentorRepo),
      getSessionsUseCase: GetSessionsUseCase(sessionRepo),
      logger: logger,
    );
  }

  group('Dashboard item serialization', () {
    test('MentorshipTask round-trips JSON accurately', () {
      final now = DateTime.utc(2026, 12, 31, 10, 0);
      final task = MentorshipTask(
        id: 't-10',
        title: 'Prepare review notes',
        dueDate: now,
        isCompleted: true,
        priority: 'high',
      );
      final restored = MentorshipTask.fromJson(
        <String, dynamic>{'id': 't-10', ...task.toJson()},
      );
      expect(restored.id, 't-10');
      expect(restored.title, 'Prepare review notes');
      expect(restored.isCompleted, isTrue);
      expect(restored.priority, 'high');
    });

    test('ActivityItem round-trips JSON accurately', () {
      final now = DateTime.utc(2026, 12, 30, 12, 0);
      final item = ActivityItem(
        id: 'a-10',
        title: 'Task Completed',
        description: 'Prepare review notes',
        timestamp: now,
        type: ActivityType.task,
      );
      final restored = ActivityItem.fromJson(
        <String, dynamic>{'id': 'a-10', ...item.toJson()},
      );
      expect(restored.type, ActivityType.task);
      expect(restored.title, 'Task Completed');
    });
  });

  group('HomeController', () {
    test('loads upcoming, completed, pending tasks, and activities', () async {
      final controller = createController();
      addTearDown(controller.dispose);

      await controller.loadDashboard();
      final data = controller.data!;

      expect(data.isLiveFirebase, isFalse);
      expect(data.upcomingSessionCount, greaterThan(0));
      expect(data.completedSessionCount, greaterThan(0));
      expect(data.pendingTaskCount, greaterThan(0));
      expect(data.recentActivities, isNotEmpty);
      expect(data.activeMentorCount, 3);
    });

    test('toggling a task updates pending count and logs recent activity',
        () async {
      final controller = createController();
      addTearDown(controller.dispose);

      await controller.loadDashboard();
      final beforePending = controller.data!.pendingTaskCount;
      final beforeActivities = controller.data!.recentActivities.length;
      final taskId = controller.data!.tasks.first.id;

      await controller.toggleTask(taskId);
      expect(controller.data!.pendingTaskCount, beforePending - 1);
      expect(controller.data!.recentActivities.length, beforeActivities + 1);
      expect(
        controller.data!.recentActivities.first.title,
        'Task Completed',
      );
    });
  });
}
