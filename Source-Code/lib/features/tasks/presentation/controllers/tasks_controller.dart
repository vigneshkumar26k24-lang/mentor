import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/tasks/domain/repositories/task_repository.dart';
import 'package:mentorio/features/tasks/domain/usecases/save_task_usecase.dart';

/// State controller managing mentorship action items and follow-up tasks,
/// including filtering, creation, editing, deletion, and status tracking
/// (`pending`, `inProgress`, `completed`).
class TasksController extends ChangeNotifier {
  TasksController({
    required TaskRepository taskRepository,
    required SaveTaskUseCase saveTaskUseCase,
    AuthController? authController,
  })  : _taskRepository = taskRepository,
        _saveTaskUseCase = saveTaskUseCase,
        _authController = authController;

  final TaskRepository _taskRepository;
  final SaveTaskUseCase _saveTaskUseCase;
  final AuthController? _authController;

  List<MentorshipTask>? _tasks;
  TaskStatus? _statusFilter;
  String? _priorityFilter;
  String? _sessionFilter;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _disposed = false;

  List<MentorshipTask>? get tasks => _tasks;
  TaskStatus? get statusFilter => _statusFilter;
  String? get priorityFilter => _priorityFilter;
  String? get sessionFilter => _sessionFilter;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  String get _defaultUserId => _authController?.currentUser?.uid ?? 'demo-user';

  int get pendingCount =>
      _tasks?.where((task) => task.status == TaskStatus.pending).length ?? 0;

  int get inProgressCount =>
      _tasks?.where((task) => task.status == TaskStatus.inProgress).length ?? 0;

  int get completedCount =>
      _tasks?.where((task) => task.status == TaskStatus.completed).length ?? 0;

  int get totalCount => _tasks?.length ?? 0;

  double get completionRate {
    final total = totalCount;
    if (total == 0) {
      return 0;
    }
    return completedCount / total;
  }

  List<MentorshipTask>? get filteredTasks {
    final source = _tasks;
    if (source == null) {
      return null;
    }
    return source.where((task) {
      if (_statusFilter != null && task.status != _statusFilter) {
        return false;
      }
      if (_priorityFilter != null &&
          task.priority.toLowerCase() != _priorityFilter!.toLowerCase()) {
        return false;
      }
      if (_sessionFilter != null &&
          _sessionFilter!.isNotEmpty &&
          task.sessionId != _sessionFilter) {
        return false;
      }
      return true;
    }).toList();
  }

  List<MentorshipTask> tasksForSession(String sessionId) {
    final source = _tasks;
    if (source == null) {
      return const <MentorshipTask>[];
    }
    return source.where((task) => task.sessionId == sessionId).toList();
  }

  void setStatusFilter(TaskStatus? status) {
    if (_statusFilter == status) {
      return;
    }
    _statusFilter = status;
    _notify();
  }

  void setPriorityFilter(String? priority) {
    final normalized =
        (priority == null || priority.isEmpty) ? null : priority.toLowerCase();
    if (_priorityFilter == normalized) {
      return;
    }
    _priorityFilter = normalized;
    _notify();
  }

  void setSessionFilter(String? sessionId) {
    final normalized =
        (sessionId == null || sessionId.isEmpty) ? null : sessionId;
    if (_sessionFilter == normalized) {
      return;
    }
    _sessionFilter = normalized;
    _notify();
  }

  void clearFilters() {
    _statusFilter = null;
    _priorityFilter = null;
    _sessionFilter = null;
    _notify();
  }

  Future<void> loadTasks({String? userIdOverride}) async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    final result = await _taskRepository.getTasks(
      userId: userIdOverride ?? _defaultUserId,
    );

    switch (result) {
      case Success<List<MentorshipTask>>(:final data):
        _tasks = data;
        _errorMessage = null;
      case ErrorResult<List<MentorshipTask>>(:final failure):
        _errorMessage = failure.message;
    }

    _isLoading = false;
    _notify();
  }

  Future<MentorshipTask?> saveTask(
    MentorshipTask task, {
    String? userIdOverride,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    _notify();

    MentorshipTask? saved;
    final result = await _saveTaskUseCase(
      userId: userIdOverride ?? _defaultUserId,
      task: task,
    );

    switch (result) {
      case Success<MentorshipTask>(:final data):
        saved = data;
        _errorMessage = null;
        await loadTasks(userIdOverride: userIdOverride);
      case ErrorResult<MentorshipTask>(:final failure):
        _errorMessage = failure.message;
    }

    _isSaving = false;
    _notify();
    return saved;
  }

  Future<Result<MentorshipTask>> updateTaskStatus(
    String taskId,
    TaskStatus status, {
    String? userIdOverride,
  }) async {
    _errorMessage = null;
    final result = await _taskRepository.updateTaskStatus(
      userId: userIdOverride ?? _defaultUserId,
      taskId: taskId,
      status: status,
    );

    switch (result) {
      case Success<MentorshipTask>():
        await loadTasks(userIdOverride: userIdOverride);
      case ErrorResult<MentorshipTask>(:final failure):
        _errorMessage = failure.message;
        _notify();
    }

    return result;
  }

  Future<Result<void>> deleteTask(
    String taskId, {
    String? userIdOverride,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    _notify();

    final result = await _taskRepository.deleteTask(
      userId: userIdOverride ?? _defaultUserId,
      taskId: taskId,
    );

    switch (result) {
      case Success<void>():
        await loadTasks(userIdOverride: userIdOverride);
      case ErrorResult<void>(:final failure):
        _errorMessage = failure.message;
    }

    _isSaving = false;
    _notify();
    return result;
  }

  void clearError() {
    _errorMessage = null;
    _notify();
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
