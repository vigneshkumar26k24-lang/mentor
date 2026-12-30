import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';

/// In-memory fallback repository implementing identical overlap and slot-block
/// conflict prevention to [SessionFirestoreRepository] for demo mode & tests.
class SessionRepositoryImpl implements SessionRepository {
  SessionRepositoryImpl({
    required this.localDataSource,
    required this.logger,
  });

  final SessionLocalDataSource localDataSource;
  final LoggerService logger;

  List<MentorshipSessionModel>? _sessions;
  int _nextId = 1;

  Future<List<MentorshipSessionModel>> _ensureLoaded() async {
    final existing = _sessions;
    if (existing != null) {
      return existing;
    }
    final fetched = await localDataSource.fetchSessions();
    final copy = List<MentorshipSessionModel>.from(fetched);
    _sessions = copy;
    return copy;
  }

  bool _matchesMentor(MentorshipSession session, String mentorId) {
    return session.mentorId == mentorId;
  }

  @override
  Future<Result<List<MentorshipSession>>> getSessions({
    String? menteeId,
  }) async {
    try {
      final sessions = await _ensureLoaded();
      final filtered = menteeId == null
          ? sessions
          : sessions.where(
              (session) =>
                  session.menteeId.isEmpty || session.menteeId == menteeId,
            );
      final sorted = List<MentorshipSession>.from(filtered)
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      return Success<List<MentorshipSession>>(sorted);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to load sessions',
        tag: 'SessionRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<List<MentorshipSession>>(CacheFailure());
    }
  }

  @override
  Future<Result<Set<String>>> getBookedSlotIds({
    required String mentorId,
    required DateTime date,
  }) async {
    try {
      final sessions = await _ensureLoaded();
      final dayStart = DateTime(date.year, date.month, date.day);
      final dayEnd = dayStart.add(const Duration(days: 1));
      final booked = <String>{};

      for (final session in sessions) {
        if (!session.blocksAvailability || !_matchesMentor(session, mentorId)) {
          continue;
        }
        final overlapsDay = session.scheduledAt.isBefore(dayEnd) &&
            session.endsAt.isAfter(dayStart);
        if (!overlapsDay) {
          continue;
        }
        final ids = session.slotIds.isNotEmpty
            ? session.slotIds
            : BookingSlotUtils.slotIdsFor(
                mentorId,
                session.scheduledAt,
                session.durationMinutes,
              );
        booked.addAll(ids);
      }

      return Success<Set<String>>(booked);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to load booked slots',
        tag: 'SessionRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<Set<String>>(CacheFailure());
    }
  }

  @override
  Future<Result<MentorshipSession>> bookMeeting(BookingRequest request) async {
    try {
      final sessions = await _ensureLoaded();
      final requiredSlotIds = BookingSlotUtils.slotIdsFor(
        request.mentorId,
        request.scheduledAt,
        request.durationMinutes,
      );

      for (final existing in sessions) {
        if (!existing.blocksAvailability ||
            !_matchesMentor(existing, request.mentorId)) {
          continue;
        }

        final existingSlots = existing.slotIds.isNotEmpty
            ? existing.slotIds
            : BookingSlotUtils.slotIdsFor(
                request.mentorId,
                existing.scheduledAt,
                existing.durationMinutes,
              );

        final slotCollision = requiredSlotIds.any(existingSlots.contains);
        final timeOverlap = BookingSlotUtils.hasOverlap(
          existing.scheduledAt,
          existing.durationMinutes,
          request.scheduledAt,
          request.durationMinutes,
        );

        if (slotCollision || timeOverlap) {
          return const ErrorResult<MentorshipSession>(
            ConflictFailure(
              message:
                  'This mentor already has a booking during the selected time. Please choose another slot.',
            ),
          );
        }
      }

      final now = DateTime.now();
      final session = MentorshipSessionModel(
        id: 'req-${now.millisecondsSinceEpoch}-${_nextId++}',
        mentorId: request.mentorId,
        menteeId: request.menteeId,
        mentorName: request.mentorName,
        topic: request.resolvedTopic,
        purpose: request.purpose,
        scheduledAt: request.scheduledAt,
        durationMinutes: request.durationMinutes,
        status: SessionStatus.requested,
        slotIds: requiredSlotIds,
        createdAt: now,
      );
      sessions.add(session);
      return Success<MentorshipSession>(session);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to book meeting',
        tag: 'SessionRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<MentorshipSession>(CacheFailure());
    }
  }

  @override
  Future<Result<void>> cancelSession(MentorshipSession session) async {
    try {
      final sessions = await _ensureLoaded();
      final index = sessions.indexWhere((item) => item.id == session.id);
      if (index == -1) {
        return const ErrorResult<void>(
          NotFoundFailure(message: 'Session could not be found.'),
        );
      }
      sessions[index] = MentorshipSessionModel.fromEntity(
        sessions[index].copyWith(status: SessionStatus.cancelled),
      );
      return const Success<void>(null);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to cancel session',
        tag: 'SessionRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<void>(CacheFailure());
    }
  }
}
