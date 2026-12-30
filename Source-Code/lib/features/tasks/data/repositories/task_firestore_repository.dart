import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/tasks/domain/repositories/task_repository.dart';

/// Cloud Firestore implementation of [TaskRepository] storing follow-up tasks
/// under `/users/{userId}/tasks/{taskId}`.
class TaskFirestoreRepository implements TaskRepository {
  const TaskFirestoreRepository({
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  Future<Result<List<MentorshipTask>>> getTasks({
    required String userId,
  }) async {
    final result = await firestoreService.getCollection(
      FirestoreCollections.userTasks(userId),
    );

    return result.fold(
      onSuccess: (docs) {
        final tasks = docs
            .map(_normalizeDates)
            .map(MentorshipTask.fromJson)
            .toList()
          ..sort((a, b) {
            final aDone = a.status == TaskStatus.completed ? 1 : 0;
            final bDone = b.status == TaskStatus.completed ? 1 : 0;
            if (aDone != bDone) {
              return aDone.compareTo(bDone);
            }
            return a.dueDate.compareTo(b.dueDate);
          });
        return Success<List<MentorshipTask>>(tasks);
      },
      onFailure: ErrorResult<List<MentorshipTask>>.new,
    );
  }

  @override
  Future<Result<MentorshipTask>> saveTask({
    required String userId,
    required MentorshipTask task,
  }) async {
    final now = DateTime.now().toUtc();
    final isNew = task.id.trim().isEmpty;
    final collection = FirestoreCollections.userTasks(userId);
    final docId = isNew
        ? firestoreService.instance.collection(collection).doc().id
        : task.id.trim();

    final saved = task.copyWith(id: docId, updatedAt: now);

    final writeResult = await firestoreService.setDocument(
      collection: collection,
      docId: docId,
      data: saved.toJson(),
      merge: true,
    );

    switch (writeResult) {
      case Success<void>():
        await firestoreService.setDocument(
          collection: FirestoreCollections.userActivities(userId),
          docId: 'act-task-${now.millisecondsSinceEpoch}',
          merge: false,
          data: <String, dynamic>{
            'title': isNew ? 'Task Created' : 'Task Updated',
            'description': saved.title,
            'timestamp': now.toIso8601String(),
            'type': 'task',
          },
        );
        return Success<MentorshipTask>(saved);
      case ErrorResult<void>(:final failure):
        return ErrorResult<MentorshipTask>(failure);
    }
  }

  @override
  Future<Result<MentorshipTask>> updateTaskStatus({
    required String userId,
    required String taskId,
    required TaskStatus status,
  }) async {
    final now = DateTime.now().toUtc();
    final collection = FirestoreCollections.userTasks(userId);

    final updateResult = await firestoreService.updateDocument(
      collection: collection,
      docId: taskId,
      data: <String, dynamic>{
        'status': status.name,
        'isCompleted': status == TaskStatus.completed,
        'updatedAt': now.toIso8601String(),
      },
    );

    switch (updateResult) {
      case Success<void>():
        final fetched = await firestoreService.getDocument(
          collection: collection,
          docId: taskId,
        );
        if (fetched case Success<Map<String, dynamic>?>(:final data)) {
          if (data != null) {
            final task = MentorshipTask.fromJson(_normalizeDates(data));
            await firestoreService.setDocument(
              collection: FirestoreCollections.userActivities(userId),
              docId: 'act-task-status-${now.millisecondsSinceEpoch}',
              merge: false,
              data: <String, dynamic>{
                'title': 'Task ${status.label}',
                'description': task.title,
                'timestamp': now.toIso8601String(),
                'type': 'task',
              },
            );
            return Success<MentorshipTask>(task);
          }
        }
        return const ErrorResult<MentorshipTask>(
          NotFoundFailure(message: 'Task could not be reloaded after update.'),
        );
      case ErrorResult<void>(:final failure):
        return ErrorResult<MentorshipTask>(failure);
    }
  }

  @override
  Future<Result<void>> deleteTask({
    required String userId,
    required String taskId,
  }) {
    return firestoreService.deleteDocument(
      collection: FirestoreCollections.userTasks(userId),
      docId: taskId,
    );
  }

  Map<String, dynamic> _normalizeDates(Map<String, dynamic> doc) {
    final normalized = Map<String, dynamic>.from(doc);
    for (final key in const <String>['dueDate', 'updatedAt']) {
      final value = normalized[key];
      if (value is Timestamp) {
        normalized[key] = value.toDate().toIso8601String();
      }
    }
    return normalized;
  }
}
