import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';

/// Validates and submits a mentor meeting booking request while preventing
/// conflicting time slots.
class BookMeetingUseCase {
  const BookMeetingUseCase(this._repository);

  final SessionRepository _repository;

  Future<Result<MentorshipSession>> call(
    BookingRequest request, {
    DateTime? nowOverride,
  }) async {
    if (request.mentorId.trim().isEmpty || request.mentorName.trim().isEmpty) {
      return const ErrorResult<MentorshipSession>(
        ValidationFailure(message: 'Please select a mentor.'),
      );
    }

    if (request.menteeId.trim().isEmpty) {
      return const ErrorResult<MentorshipSession>(
        ValidationFailure(message: 'Please sign in to request a meeting.'),
      );
    }

    final now = nowOverride ?? DateTime.now();
    if (!request.scheduledAt.isAfter(now)) {
      return const ErrorResult<MentorshipSession>(
        ValidationFailure(
          message: 'Please select a future date and time.',
        ),
      );
    }

    if (request.durationMinutes <= 0 ||
        !BookingSlotUtils.availableDurations
            .contains(request.durationMinutes)) {
      return const ErrorResult<MentorshipSession>(
        ValidationFailure(message: 'Please select a valid meeting duration.'),
      );
    }

    final purpose = request.purpose.trim();
    if (purpose.length < BookingSlotUtils.minPurposeLength) {
      return const ErrorResult<MentorshipSession>(
        ValidationFailure(
          message:
              'Please describe the meeting purpose (at least ${BookingSlotUtils.minPurposeLength} characters).',
        ),
      );
    }

    if (purpose.length > BookingSlotUtils.maxPurposeLength) {
      return const ErrorResult<MentorshipSession>(
        ValidationFailure(
          message:
              'Meeting purpose must be ${BookingSlotUtils.maxPurposeLength} characters or fewer.',
        ),
      );
    }

    return _repository.bookMeeting(
      BookingRequest(
        mentorId: request.mentorId.trim(),
        mentorName: request.mentorName.trim(),
        menteeId: request.menteeId.trim(),
        scheduledAt: request.scheduledAt,
        durationMinutes: request.durationMinutes,
        purpose: purpose,
        topic: request.topic.trim(),
      ),
    );
  }
}
