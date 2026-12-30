import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:mentorio/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:mentorio/features/tasks/domain/usecases/save_task_usecase.dart';
import 'package:mentorio/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:mentorio/features/tasks/presentation/screens/tasks_screen.dart';

class _EmptyTaskLocalDataSource implements TaskLocalDataSource {
  const _EmptyTaskLocalDataSource();

  @override
  Future<List<MentorshipTask>> fetchTasks() async => <MentorshipTask>[];
}

TasksController _createController({bool seeded = true}) {
  final repository = TaskRepositoryImpl(
    localDataSource: seeded
        ? const InMemoryTaskLocalDataSource(simulatedDelay: Duration.zero)
        : const _EmptyTaskLocalDataSource(),
    logger: const AppLogger(enabled: false),
  );
  return TasksController(
    taskRepository: repository,
    saveTaskUseCase: SaveTaskUseCase(repository),
  );
}

void main() {
  group('MentorshipTask serialization & invariants', () {
    test('keeps isCompleted and status synchronized across constructors and copyWith',
        () {
      final due = DateTime.utc(2027, 1, 15);
      final inProgress = MentorshipTask(
        id: 't-10',
        title: 'Write integration tests',
        dueDate: due,
        status: TaskStatus.inProgress,
        priority: 'high',
        description: 'Cover Firestore transactions and conflict cases.',
        sessionId: 's-1',
        sessionTopic: 'Clean Architecture Review',
        createdByRole: 'mentor',
        createdByName: 'Priya Nair',
      );

      expect(inProgress.isCompleted, isFalse);
      expect(inProgress.status, TaskStatus.inProgress);
      expect(inProgress.isAssignedByMentor, isTrue);

      final done = inProgress.copyWith(status: TaskStatus.completed);
      expect(done.isCompleted, isTrue);
      expect(done.status, TaskStatus.completed);

      final reopened = done.copyWith(isCompleted: false);
      expect(reopened.isCompleted, isFalse);
      expect(reopened.status, TaskStatus.pending);

      final parsed = MentorshipTask.fromJson(
        <String, dynamic>{'id': 't-10', ...inProgress.toJson()},
      );
      expect(parsed.status, TaskStatus.inProgress);
      expect(parsed.description, contains('Firestore transactions'));
      expect(parsed.createdByName, 'Priya Nair');
    });

    test('falls back to legacy isCompleted flag when status is missing', () {
      final legacy = MentorshipTask.fromJson(<String, dynamic>{
        'id': 'legacy-1',
        'title': 'Legacy completed item',
        'dueDate': DateTime.utc(2027, 1, 10).toIso8601String(),
        'isCompleted': true,
        'priority': 'normal',
      });
      expect(legacy.status, TaskStatus.completed);
      expect(legacy.isCompleted, isTrue);
    });

    test('detects overdue incomplete tasks accurately', () {
      final now = DateTime(2026, 12, 30, 15, 0);
      final yesterday = DateTime(2026, 12, 29, 9, 0);
      final task = MentorshipTask(
        id: 't-late',
        title: 'Overdue task',
        dueDate: yesterday,
        status: TaskStatus.pending,
      );
      expect(task.isOverdue(nowOverride: now), isTrue);

      final completed = task.copyWith(status: TaskStatus.completed);
      expect(completed.isOverdue(nowOverride: now), isFalse);
    });
  });

  group('SaveTaskUseCase & TasksController', () {
    test('rejects invalid titles or unsupported priorities', () async {
      final repository = TaskRepositoryImpl(
        localDataSource: const _EmptyTaskLocalDataSource(),
        logger: const AppLogger(enabled: false),
      );
      final useCase = SaveTaskUseCase(repository);
      final due = DateTime(2027, 1, 20);

      final shortTitle = await useCase(
        userId: 'u-1',
        task: MentorshipTask(id: '', title: 'Hi', dueDate: due),
      );
      expect(shortTitle, isA<ErrorResult<MentorshipTask>>());
      expect(
        (shortTitle as ErrorResult<MentorshipTask>).failure,
        isA<ValidationFailure>(),
      );

      final badPriority = await useCase(
        userId: 'u-1',
        task: MentorshipTask(
          id: '',
          title: 'Valid title',
          dueDate: due,
          priority: 'urgent',
        ),
      );
      expect(badPriority, isA<ErrorResult<MentorshipTask>>());
      expect(
        (badPriority as ErrorResult<MentorshipTask>).failure,
        isA<ValidationFailure>(),
      );
    });

    test('tracks pending, in-progress, and completed lifecycle and filters',
        () async {
      final controller = _createController(seeded: false);
      addTearDown(controller.dispose);

      final created = await controller.saveTask(
        MentorshipTask(
          id: '',
          title: 'Review security rules',
          description: 'Verify mentor and mentee scoping for tasks.',
          dueDate: DateTime(2027, 1, 12),
          priority: 'high',
          status: TaskStatus.pending,
          createdByRole: 'mentor',
          createdByName: 'Arjun Patel',
        ),
      );
      expect(created, isNotNull);
      expect(controller.pendingCount, 1);
      expect(controller.inProgressCount, 0);
      expect(controller.completedCount, 0);

      await controller.updateTaskStatus(created!.id, TaskStatus.inProgress);
      expect(controller.pendingCount, 0);
      expect(controller.inProgressCount, 1);

      controller.setStatusFilter(TaskStatus.inProgress);
      expect(controller.filteredTasks, hasLength(1));

      await controller.updateTaskStatus(created.id, TaskStatus.completed);
      expect(controller.completedCount, 1);
      expect(controller.completionRate, 1.0);
      expect(controller.filteredTasks, isEmpty);

      controller.clearFilters();
      expect(controller.filteredTasks, hasLength(1));

      final deleteResult = await controller.deleteTask(created.id);
      expect(deleteResult, isA<Success<void>>());
      expect(controller.totalCount, 0);
    });
  });

  testWidgets('TasksScreen renders counts, filters, and updates task status',
      (tester) async {
    final controller = _createController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TasksScreen(tasksController: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Action Items & Tasks'), findsOneWidget);
    expect(find.text('Progress Summary'), findsOneWidget);
    expect(find.text('2 Pending'), findsOneWidget);
    expect(find.text('1 In Progress'), findsOneWidget);
    expect(find.text('1 Completed'), findsOneWidget);
    expect(
      find.text('Prepare architecture questions for Priya Nair'),
      findsOneWidget,
    );

    await tester.tap(find.text('In Progress (1)'));
    await tester.pumpAndSettle();
    expect(
      find.text('Share portfolio notes before design review'),
      findsOneWidget,
    );
    expect(
      find.text('Prepare architecture questions for Priya Nair'),
      findsNothing,
    );
  });
}
