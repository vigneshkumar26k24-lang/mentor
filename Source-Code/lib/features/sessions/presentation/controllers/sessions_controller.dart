import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';

/// State controller for the Sessions feature.
class SessionsController extends ChangeNotifier {
  SessionsController({
    required GetSessionsUseCase getSessionsUseCase,
    SessionRepository? sessionRepository,
    AuthController? authController,
    UserRoleController? roleController,
  })  : _getSessionsUseCase = getSessionsUseCase,
        _sessionRepository = sessionRepository,
        _authController = authController,
        _roleController = roleController;

  final GetSessionsUseCase _getSessionsUseCase;
  final SessionRepository? _sessionRepository;
  final AuthController? _authController;
  final UserRoleController? _roleController;

  List<MentorshipSession>? _sessions;
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  List<MentorshipSession>? get sessions => _sessions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get requestedCount =>
      _sessions
          ?.where((session) => session.status == SessionStatus.requested)
          .length ??
      0;

  int get pendingCount => requestedCount;

  int get confirmedUpcomingCount =>
      _sessions
          ?.where((session) => session.status == SessionStatus.upcoming)
          .length ??
      0;

  int get upcomingCount =>
      _sessions
          ?.where(
            (session) =>
                session.status == SessionStatus.upcoming ||
                session.status == SessionStatus.requested,
          )
          .length ??
      0;

  int get completedCount =>
      _sessions
          ?.where((session) => session.status == SessionStatus.completed)
          .length ??
      0;

  int get cancelledCount =>
      _sessions
          ?.where((session) => session.status == SessionStatus.cancelled)
          .length ??
      0;

  MentorshipSession? findById(String sessionId) {
    final source = _sessions;
    if (source == null) {
      return null;
    }
    for (final session in source) {
      if (session.id == sessionId) {
        return session;
      }
    }
    return null;
  }

  String? get _scopedMenteeId {
    final role = _roleController;
    final auth = _authController;
    if (auth == null || !auth.isFirebaseConfigured) {
      return null;
    }
    if (role != null && role.isAdmin) {
      return null;
    }
    return auth.currentUser?.uid;
  }

  Future<void> loadSessions() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    final result = await _getSessionsUseCase(menteeId: _scopedMenteeId);
    result.fold(
      onSuccess: (data) {
        _sessions = data;
        _errorMessage = null;
      },
      onFailure: (failure) {
        _errorMessage = failure.message;
      },
    );

    _isLoading = false;
    _notify();
  }

  /// Cancels a scheduled or requested session and releases its reservation
  /// slots in Firestore (or local demo store).
  Future<Result<void>> cancelSession(MentorshipSession session) async {
    final repository = _sessionRepository;
    if (repository == null) {
      return const Success<void>(null);
    }

    final result = await repository.cancelSession(session);
    if (result is Success<void>) {
      await loadSessions();
    }
    return result;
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
