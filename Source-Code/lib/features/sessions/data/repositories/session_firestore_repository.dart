import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';

/// Cloud Firestore implementation of [SessionRepository].
class SessionFirestoreRepository implements SessionRepository {
  const SessionFirestoreRepository({
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  Future<Result<List<MentorshipSession>>> getSessions() async {
    final result = await firestoreService.getCollection(
      FirestoreCollections.sessions,
    );

    return result.fold(
      onSuccess: (docs) {
        final sessions = docs.map(MentorshipSessionModel.fromJson).toList();
        return Success<List<MentorshipSession>>(sessions);
      },
      onFailure: ErrorResult<List<MentorshipSession>>.new,
    );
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
}
