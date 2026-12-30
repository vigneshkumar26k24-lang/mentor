import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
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
    // Align seed upcoming slots cleanly to 30-minute boundaries so they block
    // matching times on the booking calendar in demo mode.
    final slotOneStart = DateTime(now.year, now.month, now.day + 1, 14, 0);
    final slotTwoStart = DateTime(now.year, now.month, now.day + 3, 11, 0);

    return <MentorshipSessionModel>[
      MentorshipSessionModel(
        id: 's-1',
        mentorId: 'm-1',
        topic: 'Clean Architecture Review',
        mentorName: 'Priya Nair',
        scheduledAt: slotOneStart,
        durationMinutes: 45,
        status: SessionStatus.upcoming,
        purpose:
            'Walk through folder structure, state controllers, and repository boundaries.',
        slotIds: BookingSlotUtils.slotIdsFor('m-1', slotOneStart, 45),
      ),
      MentorshipSessionModel(
        id: 's-2',
        mentorId: 'm-2',
        topic: 'Material 3 Design Tokens',
        mentorName: 'Daniel Brooks',
        scheduledAt: slotTwoStart,
        durationMinutes: 30,
        status: SessionStatus.upcoming,
        purpose:
            'Review color contrast, accessible typography, and touch target sizing.',
        slotIds: BookingSlotUtils.slotIdsFor('m-2', slotTwoStart, 30),
      ),
      MentorshipSessionModel(
        id: 's-3',
        mentorId: 'm-3',
        topic: 'Career Roadmap Check-In',
        mentorName: 'Mei-Ling Zhou',
        scheduledAt: now.subtract(const Duration(days: 5)),
        durationMinutes: 60,
        status: SessionStatus.completed,
        purpose:
            'Plan goals for transitioning from mid-level to senior engineer.',
      ),
    ];
  }
}
