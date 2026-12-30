import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';

abstract interface class TaskRepository {
  Future<Result<List<MentorshipTask>>> getTasks({required String userId});

  Future<Result<MentorshipTask>> saveTask({
    required String userId,
    required MentorshipTask task,
  });

  Future<Result<MentorshipTask>> updateTaskStatus({
    required String userId,
    required String taskId,
    required TaskStatus status,
  });

  Future<Result<void>> deleteTask({
    required String userId,
    required String taskId,
  });
}
