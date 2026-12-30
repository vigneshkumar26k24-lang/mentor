import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

abstract interface class SessionRepository {
  Future<Result<List<MentorshipSession>>> getSessions({String? menteeId});

  /// Returns active 30-minute reservation slot IDs for [mentorId] covering
  /// [date] so the booking UI can disable conflicting times.
  Future<Result<Set<String>>> getBookedSlotIds({
    required String mentorId,
    required DateTime date,
  });

  /// Atomically reserves the requested mentor slot(s) and saves the meeting
  /// request. Returns [ConflictFailure] when any overlapping block is already
  /// booked.
  Future<Result<MentorshipSession>> bookMeeting(BookingRequest request);

  /// Cancels a session and releases its reservation slot lock(s).
  Future<Result<void>> cancelSession(MentorshipSession session);
}
