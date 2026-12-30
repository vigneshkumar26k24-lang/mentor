import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/tasks/domain/repositories/task_repository.dart';

/// Validates and normalizes a mentorship follow-up task before saving.
class SaveTaskUseCase {
  const SaveTaskUseCase(this._repository);

  static const int minTitleLength = 3;
  static const int maxTitleLength = 120;
  static const int maxDescriptionLength = 1000;
  static const List<String> allowedPriorities = <String>[
    'low',
    'normal',
    'high',
  ];

  final TaskRepository _repository;

  Future<Result<MentorshipTask>> call({
    required String userId,
    required MentorshipTask task,
  }) async {
    final trimmedUserId = userId.trim();
    if (trimmedUserId.isEmpty) {
      return const ErrorResult<MentorshipTask>(
        ValidationFailure(message: 'Please sign in to save follow-up tasks.'),
      );
    }

    final title = task.title.trim();
    if (title.length < minTitleLength) {
      return const ErrorResult<MentorshipTask>(
        ValidationFailure(
          message:
              'Task title must be at least $minTitleLength characters long.',
        ),
      );
    }
    if (title.length > maxTitleLength) {
      return const ErrorResult<MentorshipTask>(
        ValidationFailure(
          message: 'Task title must be $maxTitleLength characters or fewer.',
        ),
      );
    }

    final description = task.description.trim();
    if (description.length > maxDescriptionLength) {
      return const ErrorResult<MentorshipTask>(
        ValidationFailure(
          message:
              'Task description must be $maxDescriptionLength characters or fewer.',
        ),
      );
    }

    final normalizedPriority = task.priority.trim().toLowerCase();
    if (!allowedPriorities.contains(normalizedPriority)) {
      return const ErrorResult<MentorshipTask>(
        ValidationFailure(message: 'Please select a valid priority level.'),
      );
    }

    final normalizedRole =
        task.createdByRole.trim().toLowerCase() == 'mentor' ? 'mentor' : 'user';

    final normalized = task.copyWith(
      title: title,
      description: description,
      priority: normalizedPriority,
      createdByRole: normalizedRole,
      createdByName: task.createdByName.trim(),
      updatedAt: DateTime.now().toUtc(),
    );

    return _repository.saveTask(
      userId: trimmedUserId,
      task: normalized,
    );
  }
}
