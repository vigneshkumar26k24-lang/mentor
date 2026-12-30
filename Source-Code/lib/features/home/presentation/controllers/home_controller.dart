import 'package:flutter/foundation.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';

/// Snapshot displayed on the Mentorio home dashboard.
class HomeDashboardData {
  const HomeDashboardData({
    required this.activeMentorCount,
    required this.upcomingSessionCount,
    required this.completedSessionCount,
    required this.nextSession,
  });

  final int activeMentorCount;
  final int upcomingSessionCount;
  final int completedSessionCount;
  final MentorshipSession? nextSession;
}

/// Controller coordinating dashboard summary data for the Home screen.
class HomeController extends ChangeNotifier {
  HomeController({
    required GetMentorsUseCase getMentorsUseCase,
    required GetSessionsUseCase getSessionsUseCase,
  })  : _getMentorsUseCase = getMentorsUseCase,
        _getSessionsUseCase = getSessionsUseCase;

  final GetMentorsUseCase _getMentorsUseCase;
  final GetSessionsUseCase _getSessionsUseCase;

  HomeDashboardData? _data;
  bool _isLoading = false;
  String? _errorMessage;

  HomeDashboardData? get data => _data;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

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

    var upcomingCount = 0;
    var completedCount = 0;
    MentorshipSession? nextSession;

    sessionsResult.fold(
      onSuccess: (sessions) {
        final upcoming = sessions
            .where((session) => session.status == SessionStatus.upcoming)
            .toList()
          ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

        upcomingCount = upcoming.length;
        completedCount = sessions
            .where((session) => session.status == SessionStatus.completed)
            .length;
        nextSession = upcoming.isNotEmpty ? upcoming.first : null;
      },
      onFailure: (failure) {
        error ??= failure.message;
      },
    );

    if (error != null) {
      _errorMessage = error;
    } else {
      _data = HomeDashboardData(
        activeMentorCount: mentorCount,
        upcomingSessionCount: upcomingCount,
        completedSessionCount: completedCount,
        nextSession: nextSession,
      );
    }

    _isLoading = false;
    notifyListeners();
  }
}
