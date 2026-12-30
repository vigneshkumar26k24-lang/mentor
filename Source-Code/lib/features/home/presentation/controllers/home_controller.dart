import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';
import 'package:mentorio/features/tasks/domain/repositories/task_repository.dart';

/// Complete snapshot rendered on the personalized Mentorio user dashboard.
class HomeDashboardData {
  const HomeDashboardData({
    required this.activeMentorCount,
    required this.upcomingSessions,
    required this.completedSessions,
    required this.tasks,
    required this.recentActivities,
    this.isLiveFirebase = false,
  });

  final int activeMentorCount;
  final List<MentorshipSession> upcomingSessions;
  final List<MentorshipSession> completedSessions;
  final List<MentorshipTask> tasks;
  final List<ActivityItem> recentActivities;
  final bool isLiveFirebase;

  int get upcomingSessionCount => upcomingSessions.length;
  int get completedSessionCount => completedSessions.length;
  List<MentorshipTask> get pendingTasks =>
      tasks.where((task) => !task.isCompleted).toList();
  int get pendingTaskCount => pendingTasks.length;
  MentorshipSession? get nextSession =>
      upcomingSessions.isNotEmpty ? upcomingSessions.first : null;
}

/// Coordinates real-time Cloud Firestore streams for the personalized user
/// dashboard (upcoming/completed mentor meetings, pending tasks, and recent
/// activities), falling back cleanly to local seed data before Firebase is
/// configured.
class HomeController extends ChangeNotifier {
  HomeController({
    required GetMentorsUseCase getMentorsUseCase,
    required GetSessionsUseCase getSessionsUseCase,
    TaskRepository? taskRepository,
    FirebaseService? firebaseService,
    AuthController? authController,
    LoggerService? logger,
  })  : _getMentorsUseCase = getMentorsUseCase,
        _getSessionsUseCase = getSessionsUseCase,
        _taskRepository = taskRepository,
        _firebaseService = firebaseService,
        _authController = authController,
        _logger = logger ?? const AppLogger(enabled: false);

  final GetMentorsUseCase _getMentorsUseCase;
  final GetSessionsUseCase _getSessionsUseCase;
  final TaskRepository? _taskRepository;
  final FirebaseService? _firebaseService;
  final AuthController? _authController;
  final LoggerService _logger;

  HomeDashboardData? _data;
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  // Live Firestore caches & subscriptions.
  bool _liveSubscribed = false;
  String? _subscribedUid;
  StreamSubscription<List<Map<String, dynamic>>>? _mentorsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _sessionsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _tasksSub;
  StreamSubscription<List<Map<String, dynamic>>>? _activitiesSub;

  int _liveMentorCount = 0;
  List<MentorshipSession> _liveSessions = <MentorshipSession>[];
  List<MentorshipTask> _liveTasks = <MentorshipTask>[];
  List<ActivityItem> _liveActivities = <ActivityItem>[];

  HomeDashboardData? get data => _data;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get _canUseLiveFirebase =>
      (_firebaseService?.isInitialized ?? false) &&
      _authController?.currentUser != null;

  Future<void> loadDashboard() async {
    if (_canUseLiveFirebase) {
      final uid = _authController!.currentUser!.uid;
      if (!_liveSubscribed || _subscribedUid != uid) {
        await _startLiveStreams(uid);
      }
      return;
    }

    await _cancelStreams();
    _isLoading = true;
    _errorMessage = null;
    _notify();

    final mentorsResult = await _getMentorsUseCase();
    final sessionsResult = await _getSessionsUseCase();

    var mentorCount = 0;
    String? error;

    mentorsResult.fold(
      onSuccess: (mentors) {
        mentorCount = mentors.where((mentor) => mentor.isAvailable).length;
      },
      onFailure: (failure) {
        error = failure.message;
      },
    );

    final upcoming = <MentorshipSession>[];
    final completed = <MentorshipSession>[];

    sessionsResult.fold(
      onSuccess: (sessions) {
        for (final session in sessions) {
          if (session.status == SessionStatus.upcoming ||
              session.status == SessionStatus.requested) {
            upcoming.add(session);
          } else if (session.status == SessionStatus.completed) {
            completed.add(session);
          }
        }
        upcoming.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
        completed.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
      },
      onFailure: (failure) {
        error ??= failure.message;
      },
    );

    var tasks = _seedTasks();
    final taskRepo = _taskRepository;
    if (taskRepo != null) {
      final tasksResult = await taskRepo.getTasks(userId: 'demo-user');
      tasksResult.fold(
        onSuccess: (loadedTasks) => tasks = loadedTasks,
        onFailure: (_) {},
      );
    }

    if (error != null) {
      _errorMessage = error;
    } else {
      _data = HomeDashboardData(
        activeMentorCount: mentorCount,
        upcomingSessions: upcoming,
        completedSessions: completed,
        tasks: tasks,
        recentActivities: _seedActivities(),
        isLiveFirebase: false,
      );
    }

    _isLoading = false;
    _notify();
  }

  /// Toggles a task's completion status live in Cloud Firestore (or locally in
  /// demo mode) and records an entry in Recent Activities.
  Future<void> toggleTask(String taskId) async {
    final current = _data;
    if (current == null) {
      return;
    }

    final index = current.tasks.indexWhere((task) => task.id == taskId);
    if (index == -1) {
      return;
    }

    final target = current.tasks[index];
    final updatedTask = target.copyWith(isCompleted: !target.isCompleted);
    final activity = ActivityItem(
      id: 'act-${DateTime.now().millisecondsSinceEpoch}',
      title: updatedTask.isCompleted ? 'Task Completed' : 'Task Reopened',
      description: updatedTask.title,
      timestamp: DateTime.now(),
      type: ActivityType.task,
    );

    if (_canUseLiveFirebase) {
      final uid = _authController!.currentUser!.uid;
      final firestore = _firebaseService!.firestore;
      await firestore.setDocument(
        collection: FirestoreCollections.userTasks(uid),
        docId: updatedTask.id,
        merge: true,
        data: <String, dynamic>{
          'isCompleted': updatedTask.isCompleted,
          'status': updatedTask.status.name,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
      await firestore.setDocument(
        collection: FirestoreCollections.userActivities(uid),
        docId: activity.id,
        merge: false,
        data: activity.toJson(),
      );
      return; // Live stream updates `_data` automatically.
    }

    if (_taskRepository != null) {
      await _taskRepository.updateTaskStatus(
        userId: 'demo-user',
        taskId: updatedTask.id,
        status: updatedTask.status,
      );
    }

    final updatedTasks = List<MentorshipTask>.from(current.tasks);
    updatedTasks[index] = updatedTask;
    final updatedActivities = <ActivityItem>[
      activity,
      ...current.recentActivities,
    ];

    _data = HomeDashboardData(
      activeMentorCount: current.activeMentorCount,
      upcomingSessions: current.upcomingSessions,
      completedSessions: current.completedSessions,
      tasks: updatedTasks,
      recentActivities: updatedActivities,
      isLiveFirebase: false,
    );
    _notify();
  }

  Future<void> _startLiveStreams(String uid) async {
    await _cancelStreams();
    _liveSubscribed = true;
    _subscribedUid = uid;
    _isLoading = true;
    _errorMessage = null;
    _notify();

    final firestore = _firebaseService!.firestore;

    void handleError(Object error) {
      _logger.error(
        'Live dashboard stream error: $error',
        tag: 'HomeController',
      );
      _errorMessage = 'Unable to sync live Firebase data. Please retry.';
      _isLoading = false;
      _notify();
    }

    _mentorsSub = firestore
        .watchCollection(FirestoreCollections.mentors)
        .listen(
      (docs) {
        _liveMentorCount =
            docs.where((doc) => doc['isAvailable'] == true).length;
        _rebuildLiveSnapshot();
      },
      onError: handleError,
    );

    _sessionsSub = firestore
        .watchCollection(
          FirestoreCollections.sessions,
          whereField: 'menteeId',
          isEqualTo: uid,
        )
        .listen(
      (docs) {
        _liveSessions = docs.map(MentorshipSessionModel.fromJson).toList();
        _rebuildLiveSnapshot();
      },
      onError: handleError,
    );

    _tasksSub = firestore
        .watchCollection(FirestoreCollections.userTasks(uid))
        .listen(
      (docs) {
        _liveTasks = docs.map(MentorshipTask.fromJson).toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
        _rebuildLiveSnapshot();
      },
      onError: handleError,
    );

    _activitiesSub = firestore
        .watchCollection(FirestoreCollections.userActivities(uid), limit: 15)
        .listen(
      (docs) {
        _liveActivities = docs.map(ActivityItem.fromJson).toList()
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        _rebuildLiveSnapshot();
      },
      onError: handleError,
    );
  }

  void _rebuildLiveSnapshot() {
    final upcoming = _liveSessions
        .where(
          (session) =>
              session.status == SessionStatus.upcoming ||
              session.status == SessionStatus.requested,
        )
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    final completed = _liveSessions
        .where((session) => session.status == SessionStatus.completed)
        .toList()
      ..sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));

    _data = HomeDashboardData(
      activeMentorCount: _liveMentorCount,
      upcomingSessions: upcoming,
      completedSessions: completed,
      tasks: _liveTasks,
      recentActivities: _liveActivities,
      isLiveFirebase: true,
    );
    _errorMessage = null;
    _isLoading = false;
    _notify();
  }

  static List<MentorshipTask> _seedTasks() {
    final now = DateTime.now();
    return <MentorshipTask>[
      MentorshipTask(
        id: 't-1',
        title: 'Prepare architecture questions for Priya Nair',
        dueDate: now.add(const Duration(days: 1)),
        priority: 'high',
      ),
      MentorshipTask(
        id: 't-2',
        title: 'Share portfolio notes before design review',
        dueDate: now.add(const Duration(days: 2)),
        priority: 'normal',
      ),
      MentorshipTask(
        id: 't-3',
        title: 'Update career interests in your profile',
        dueDate: now.add(const Duration(days: 4)),
        priority: 'normal',
      ),
    ];
  }

  static List<ActivityItem> _seedActivities() {
    final now = DateTime.now();
    return <ActivityItem>[
      ActivityItem(
        id: 'a-1',
        title: 'Session Confirmed',
        description: 'Clean Architecture Review with Priya Nair',
        timestamp: now.subtract(const Duration(hours: 2)),
        type: ActivityType.meeting,
      ),
      ActivityItem(
        id: 'a-2',
        title: 'Meeting Completed',
        description: 'Career Roadmap Check-In with Mei-Ling Zhou',
        timestamp: now.subtract(const Duration(days: 2)),
        type: ActivityType.meeting,
      ),
      ActivityItem(
        id: 'a-3',
        title: 'Profile Updated',
        description: 'Added Flutter Development to career interests',
        timestamp: now.subtract(const Duration(days: 3)),
        type: ActivityType.profile,
      ),
    ];
  }

  Future<void> _cancelStreams() async {
    _liveSubscribed = false;
    _subscribedUid = null;
    await _mentorsSub?.cancel();
    await _sessionsSub?.cancel();
    await _tasksSub?.cancel();
    await _activitiesSub?.cancel();
    _mentorsSub = null;
    _sessionsSub = null;
    _tasksSub = null;
    _activitiesSub = null;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_cancelStreams());
    super.dispose();
  }
}
