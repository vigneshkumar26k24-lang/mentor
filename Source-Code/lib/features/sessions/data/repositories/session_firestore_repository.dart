import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';

class _SlotConflictException implements Exception {
  const _SlotConflictException(this.message);

  final String message;
}

/// Cloud Firestore implementation of [SessionRepository].
///
/// Uses an atomic Firestore transaction across `/bookingSlots/{slotId}` and
/// `/sessions/{sessionId}` to prevent double-bookings and overlapping durations
/// even under concurrent requests from multiple users.
class SessionFirestoreRepository implements SessionRepository {
  const SessionFirestoreRepository({
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  Future<Result<List<MentorshipSession>>> getSessions({
    String? menteeId,
  }) async {
    try {
      Query<Map<String, dynamic>> query =
          firestoreService.instance.collection(FirestoreCollections.sessions);
      if (menteeId != null && menteeId.isNotEmpty) {
        query = query.where('menteeId', isEqualTo: menteeId);
      }
      final snapshot = await query.get();
      final sessions = snapshot.docs
          .map(
            (doc) => <String, dynamic>{
              'id': doc.id,
              ...doc.data(),
            },
          )
          .map(_normalizeFirestoreDates)
          .map(MentorshipSessionModel.fromJson)
          .toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      return Success<List<MentorshipSession>>(sessions);
    } on FirebaseException catch (error) {
      return ErrorResult<List<MentorshipSession>>(
        FirebaseFailure(
          message: error.message ?? 'Unable to load sessions.',
          code: error.code,
        ),
      );
    } on Object {
      return const ErrorResult<List<MentorshipSession>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<Set<String>>> getBookedSlotIds({
    required String mentorId,
    required DateTime date,
  }) async {
    try {
      final snapshot = await firestoreService.instance
          .collection(FirestoreCollections.bookingSlots)
          .where('mentorId', isEqualTo: mentorId)
          .get();

      // Add a generous 1-hour buffer on either side of the local day window so
      // UTC/local boundary conversions can never miss a conflicting block.
      final dayStartUtcMs = DateTime(date.year, date.month, date.day)
          .toUtc()
          .subtract(const Duration(hours: 1))
          .millisecondsSinceEpoch;
      final dayEndUtcMs = DateTime(date.year, date.month, date.day + 1)
          .toUtc()
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch;

      final booked = <String>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final blockStartMs = data['blockStartMs'];
        if (blockStartMs is int &&
            blockStartMs >= dayStartUtcMs &&
            blockStartMs <= dayEndUtcMs) {
          booked.add(doc.id);
        }
      }
      return Success<Set<String>>(booked);
    } on FirebaseException catch (error) {
      return ErrorResult<Set<String>>(
        FirebaseFailure(
          message: error.message ?? 'Unable to check mentor availability.',
          code: error.code,
        ),
      );
    } on Object {
      return const ErrorResult<Set<String>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<MentorshipSession>> bookMeeting(BookingRequest request) async {
    final db = firestoreService.instance;
    final sessionsCollection = db.collection(FirestoreCollections.sessions);
    final slotsCollection = db.collection(FirestoreCollections.bookingSlots);

    final sessionRef = sessionsCollection.doc();
    final blockStarts = BookingSlotUtils.blockStartsFor(
      request.scheduledAt,
      request.durationMinutes,
    );
    final slotIds = blockStarts
        .map((start) => BookingSlotUtils.slotIdForBlock(request.mentorId, start))
        .toList(growable: false);
    final now = DateTime.now().toUtc();

    final session = MentorshipSessionModel(
      id: sessionRef.id,
      mentorId: request.mentorId,
      menteeId: request.menteeId,
      mentorName: request.mentorName,
      topic: request.resolvedTopic,
      purpose: request.purpose,
      scheduledAt: request.scheduledAt.toUtc(),
      durationMinutes: request.durationMinutes,
      status: SessionStatus.requested,
      slotIds: slotIds,
      createdAt: now,
    );

    try {
      await db.runTransaction<void>((transaction) async {
        // Firestore requires all transaction reads to happen before any writes.
        final slotRefs = slotIds
            .map(slotsCollection.doc)
            .toList(growable: false);
        for (final slotRef in slotRefs) {
          final existing = await transaction.get(slotRef);
          if (existing.exists) {
            throw const _SlotConflictException(
              'This mentor was just booked for that time. Please pick another slot.',
            );
          }
        }

        // Write non-sensitive slot locks first (create-only in security rules).
        for (var i = 0; i < slotRefs.length; i++) {
          transaction.set(
            slotRefs[i],
            <String, dynamic>{
              'mentorId': request.mentorId,
              'menteeId': request.menteeId,
              'sessionId': session.id,
              'blockStartMs': blockStarts[i].millisecondsSinceEpoch,
              'blockStart': blockStarts[i].toIso8601String(),
              'createdAt': now.toIso8601String(),
            },
          );
        }

        // Persist the full meeting request document scoped to participants.
        transaction.set(sessionRef, session.toJson());
      });

      // Best-effort activity feed entry (does not roll back confirmed booking).
      await firestoreService.setDocument(
        collection: FirestoreCollections.userActivities(request.menteeId),
        docId: 'act-${now.millisecondsSinceEpoch}',
        merge: false,
        data: <String, dynamic>{
          'title': 'Meeting Requested',
          'description': '${session.topic} with ${session.mentorName}',
          'timestamp': now.toIso8601String(),
          'type': 'meeting',
        },
      );

      return Success<MentorshipSession>(session);
    } on _SlotConflictException catch (conflict) {
      return ErrorResult<MentorshipSession>(
        ConflictFailure(message: conflict.message),
      );
    } on FirebaseException catch (error) {
      // If security rules reject slot overwrite on a concurrent race, surface
      // a user-friendly conflict error when appropriate.
      if (error.code == 'already-exists' || error.code == 'aborted') {
        return const ErrorResult<MentorshipSession>(
          ConflictFailure(
            message:
                'This time slot was just reserved by another request. Please select a different time.',
          ),
        );
      }
      return ErrorResult<MentorshipSession>(
        FirebaseFailure(
          message: error.message ?? 'Unable to save meeting request.',
          code: error.code,
        ),
      );
    } on Object {
      return const ErrorResult<MentorshipSession>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> cancelSession(MentorshipSession session) async {
    final db = firestoreService.instance;
    final sessionRef =
        db.collection(FirestoreCollections.sessions).doc(session.id);
    final slotsCollection = db.collection(FirestoreCollections.bookingSlots);

    final slotIds = session.slotIds.isNotEmpty
        ? session.slotIds
        : (session.mentorId.isNotEmpty
            ? BookingSlotUtils.slotIdsFor(
                session.mentorId,
                session.scheduledAt,
                session.durationMinutes,
              )
            : const <String>[]);

    try {
      await db.runTransaction<void>((transaction) async {
        final sessionSnap = await transaction.get(sessionRef);
        final slotRefs = slotIds
            .map(slotsCollection.doc)
            .toList(growable: false);
        final slotSnaps = <DocumentSnapshot<Map<String, dynamic>>>[];
        for (final slotRef in slotRefs) {
          slotSnaps.add(await transaction.get(slotRef));
        }

        if (sessionSnap.exists) {
          transaction.update(
            sessionRef,
            <String, dynamic>{
              'status': SessionStatus.cancelled.name,
              'updatedAt': DateTime.now().toUtc().toIso8601String(),
            },
          );
        }

        // Only release locks owned by this specific session.
        for (var i = 0; i < slotRefs.length; i++) {
          final snap = slotSnaps[i];
          if (snap.exists && snap.data()?['sessionId'] == session.id) {
            transaction.delete(slotRefs[i]);
          }
        }
      });

      return const Success<void>(null);
    } on FirebaseException catch (error) {
      return ErrorResult<void>(
        FirebaseFailure(
          message: error.message ?? 'Unable to cancel session.',
          code: error.code,
        ),
      );
    } on Object {
      return const ErrorResult<void>(UnexpectedFailure());
    }
  }

  /// Creates or updates a session document scoped to participants.
  Future<Result<void>> upsertSession({
    required MentorshipSessionModel session,
    required String menteeId,
    required String mentorId,
  }) {
    return firestoreService.setDocument(
      collection: FirestoreCollections.sessions,
      docId: session.id,
      data: <String, dynamic>{
        ...session.toJson(),
        'menteeId': menteeId,
        'mentorId': mentorId,
      },
    );
  }

  Map<String, dynamic> _normalizeFirestoreDates(Map<String, dynamic> doc) {
    final normalized = Map<String, dynamic>.from(doc);
    final scheduledAt = normalized['scheduledAt'];
    if (scheduledAt is Timestamp) {
      normalized['scheduledAt'] = scheduledAt.toDate().toIso8601String();
    }
    final createdAt = normalized['createdAt'];
    if (createdAt is Timestamp) {
      normalized['createdAt'] = createdAt.toDate().toIso8601String();
    }
    return normalized;
  }
}
