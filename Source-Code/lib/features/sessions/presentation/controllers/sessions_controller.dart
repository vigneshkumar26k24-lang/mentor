import 'package:flutter/foundation.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';

/// State controller for the Sessions feature.
class SessionsController extends ChangeNotifier {
  SessionsController({required GetSessionsUseCase getSessionsUseCase})
      : _getSessionsUseCase = getSessionsUseCase;

  final GetSessionsUseCase _getSessionsUseCase;

  List<MentorshipSession>? _sessions;
  bool _isLoading = false;
  String? _errorMessage;

  List<MentorshipSession>? get sessions => _sessions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get upcomingCount =>
      _sessions
          ?.where((session) => session.status == SessionStatus.upcoming)
          .length ??
      0;

  int get completedCount =>
      _sessions
          ?.where((session) => session.status == SessionStatus.completed)
          .length ??
      0;

  Future<void> loadSessions() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final result = await _getSessionsUseCase();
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
    notifyListeners();
  }
}
