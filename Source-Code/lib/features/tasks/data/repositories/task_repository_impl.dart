import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:mentorio/features/tasks/domain/repositories/task_repository.dart';

/// In-memory fallback repository for demo mode and unit/widget tests.
class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl({
    required this.localDataSource,
    required this.logger,
  });

  final TaskLocalDataSource localDataSource;
  final LoggerService logger;

  Map<String, MentorshipTask>? _tasks;
  int _nextId = 1;

  Future<Map<String, MentorshipTask>> _ensureLoaded() async {
    final existing = _tasks;
    if (existing != null) {
      return existing;
    }
    final seeded = await localDataSource.fetchTasks();
    final map = <String, MentorshipTask>{
      for (final task in seeded) task.id: task,
    };
    _tasks = map;
    return map;
  }

  List<MentorshipTask> _sorted(Iterable<MentorshipTask> items) {
    final list = List<MentorshipTask>.from(items)
      ..sort((a, b) {
        final aDone = a.status == TaskStatus.completed ? 1 : 0;
        final bDone = b.status == TaskStatus.completed ? 1 : 0;
        if (aDone != bDone) {
          return aDone.compareTo(bDone);
        }
        final dateCmp = a.dueDate.compareTo(b.dueDate);
        if (dateCmp != 0) {
          return dateCmp;
        }
        return _priorityRank(b.taskPriority)
            .compareTo(_priorityRank(a.taskPriority));
      });
    return list;
  }

  int _priorityRank(TaskPriority priority) => switch (priority) {
        TaskPriority.high => 3,
        TaskPriority.normal => 2,
        TaskPriority.low => 1,
      };

  @override
  Future<Result<List<MentorshipTask>>> getTasks({
    required String userId,
  }) async {
    try {
      final tasks = await _ensureLoaded();
      return Success<List<MentorshipTask>>(_sorted(tasks.values));
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to load tasks',
        tag: 'TaskRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<List<MentorshipTask>>(CacheFailure());
    }
  }

  @override
  Future<Result<MentorshipTask>> saveTask({
    required String userId,
    required MentorshipTask task,
  }) async {
    try {
      final tasks = await _ensureLoaded();
      final now = DateTime.now().toUtc();
      final resolvedId = task.id.trim().isEmpty
          ? 't-${now.millisecondsSinceEpoch}-${_nextId++}'
          : task.id.trim();
      final saved = task.copyWith(id: resolvedId, updatedAt: now);
      tasks[resolvedId] = saved;
      return Success<MentorshipTask>(saved);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to save task',
        tag: 'TaskRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<MentorshipTask>(CacheFailure());
    }
  }

  @override
  Future<Result<MentorshipTask>> updateTaskStatus({
    required String userId,
    required String taskId,
    required TaskStatus status,
  }) async {
    try {
      final tasks = await _ensureLoaded();
      final existing = tasks[taskId];
      if (existing == null) {
        return const ErrorResult<MentorshipTask>(
          NotFoundFailure(message: 'Task could not be found.'),
        );
      }
      final updated = existing.copyWith(
        status: status,
        updatedAt: DateTime.now().toUtc(),
      );
      tasks[taskId] = updated;
      return Success<MentorshipTask>(updated);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to update task status',
        tag: 'TaskRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<MentorshipTask>(CacheFailure());
    }
  }

  @override
  Future<Result<void>> deleteTask({
    required String userId,
    required String taskId,
  }) async {
    try {
      final tasks = await _ensureLoaded();
      tasks.remove(taskId);
      return const Success<void>(null);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to delete task',
        tag: 'TaskRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(CacheFailure());
    }
  }
}
