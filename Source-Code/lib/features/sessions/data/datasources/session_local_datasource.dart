import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

abstract interface class SessionLocalDataSource {
  Future<List<MentorshipSessionModel>> fetchSessions();
}

class InMemorySessionLocalDataSource implements SessionLocalDataSource {
  const InMemorySessionLocalDataSource({
    this.simulatedDelay = AppConstants.simulatedLatency,
  });

  final Duration simulatedDelay;

  @override
  Future<List<MentorshipSessionModel>> fetchSessions() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final now = DateTime.now();
    return <MentorshipSessionModel>[
      MentorshipSessionModel(
        id: 's-1',
        topic: 'Clean Architecture Review',
        mentorName: 'Priya Nair',
        scheduledAt: now.add(const Duration(days: 1, hours: 3)),
        durationMinutes: 45,
        status: SessionStatus.upcoming,
      ),
      MentorshipSessionModel(
        id: 's-2',
        topic: 'Material 3 Design Tokens',
        mentorName: 'Daniel Brooks',
        scheduledAt: now.add(const Duration(days: 3, hours: 1)),
        durationMinutes: 30,
        status: SessionStatus.upcoming,
      ),
      MentorshipSessionModel(
        id: 's-3',
        topic: 'Career Roadmap Check-In',
        mentorName: 'Mei-Ling Zhou',
        scheduledAt: now.subtract(const Duration(days: 5)),
        durationMinutes: 60,
        status: SessionStatus.completed,
      ),
    ];
  }
}
