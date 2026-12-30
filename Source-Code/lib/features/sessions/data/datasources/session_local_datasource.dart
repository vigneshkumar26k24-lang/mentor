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
    // Align seed upcoming/pending slots cleanly to 30-minute boundaries so they
    // block matching times on the booking calendar in demo mode.
    final slotOneStart = DateTime(now.year, now.month, now.day + 1, 14, 0);
    final slotTwoStart = DateTime(now.year, now.month, now.day + 3, 11, 0);
    final pendingSlotStart = DateTime(now.year, now.month, now.day + 5, 16, 0);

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
        notes: 'Bring the latest PR diff and test coverage summary.',
        meetingLink: 'https://meet.mentorio.example/s-1-arch-review',
        slotIds: BookingSlotUtils.slotIdsFor('m-1', slotOneStart, 45),
        createdAt: now.subtract(const Duration(days: 2)),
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
        notes: 'Confirm light and dark mode badge contrast values.',
        meetingLink: 'https://meet.mentorio.example/s-2-design-tokens',
        slotIds: BookingSlotUtils.slotIdsFor('m-2', slotTwoStart, 30),
        createdAt: now.subtract(const Duration(days: 1)),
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
        notes:
            'Agreed on three measurable milestones: lead architecture design review, mentor one intern, and improve CI reliability.',
        meetingLink: 'https://meet.mentorio.example/s-3-career-roadmap',
        createdAt: now.subtract(const Duration(days: 12)),
        updatedAt: now.subtract(const Duration(days: 5)),
      ),
      MentorshipSessionModel(
        id: 's-4',
        mentorId: 'm-4',
        topic: 'PostgreSQL Schema Tuning',
        mentorName: 'Arjun Patel',
        scheduledAt: pendingSlotStart,
        durationMinutes: 45,
        status: SessionStatus.requested,
        purpose:
            'Evaluate composite index strategies and query execution plans for reporting.',
        notes: 'Awaiting mentor confirmation of the requested slot.',
        slotIds: BookingSlotUtils.slotIdsFor('m-4', pendingSlotStart, 45),
        createdAt: now.subtract(const Duration(hours: 6)),
      ),
      MentorshipSessionModel(
        id: 's-5',
        mentorId: 'm-1',
        topic: 'State Management Debugging',
        mentorName: 'Priya Nair',
        scheduledAt: now.subtract(const Duration(days: 14)),
        durationMinutes: 30,
        status: SessionStatus.cancelled,
        purpose: 'Investigate redundant widget rebuilds on the dashboard screen.',
        cancellationReason:
            'Resolved asynchronously before the meeting; rescheduled to the architecture review session.',
        createdAt: now.subtract(const Duration(days: 18)),
        updatedAt: now.subtract(const Duration(days: 15)),
      ),
    ];
  }
}
