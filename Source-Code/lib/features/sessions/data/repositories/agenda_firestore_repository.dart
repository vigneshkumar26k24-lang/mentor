import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/features/sessions/data/models/meeting_agenda_model.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/repositories/agenda_repository.dart';

/// Cloud Firestore implementation of [AgendaRepository].
///
/// Stores one canonical agenda per meeting under `/agendas/{sessionId}` scoped
/// to the owning mentee, assigned mentor, and admins.
class AgendaFirestoreRepository implements AgendaRepository {
  const AgendaFirestoreRepository({
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  Future<Result<MeetingAgenda?>> getAgendaForSession(String sessionId) async {
    final result = await firestoreService.getDocument(
      collection: FirestoreCollections.agendas,
      docId: sessionId,
    );

    return result.fold(
      onSuccess: (doc) {
        if (doc == null) {
          return const Success<MeetingAgenda?>(null);
        }
        return Success<MeetingAgenda?>(
          MeetingAgendaModel.fromJson(_normalizeDates(doc)),
        );
      },
      onFailure: ErrorResult<MeetingAgenda?>.new,
    );
  }

  @override
  Future<Result<List<MeetingAgenda>>> getAgendas({String? ownerId}) async {
    try {
      Query<Map<String, dynamic>> query =
          firestoreService.instance.collection(FirestoreCollections.agendas);
      if (ownerId != null && ownerId.isNotEmpty) {
        query = query.where('ownerId', isEqualTo: ownerId);
      }
      final snapshot = await query.get();
      final agendas = snapshot.docs
          .map(
            (doc) => <String, dynamic>{
              'id': doc.id,
              ...doc.data(),
            },
          )
          .map(_normalizeDates)
          .map(MeetingAgendaModel.fromJson)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return Success<List<MeetingAgenda>>(agendas);
    } on FirebaseException catch (error) {
      return ErrorResult<List<MeetingAgenda>>(
        FirebaseFailure(
          message: error.message ?? 'Unable to load meeting agendas.',
          code: error.code,
        ),
      );
    } on Object {
      return const ErrorResult<List<MeetingAgenda>>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<MeetingAgenda>> saveAgenda(MeetingAgenda agenda) async {
    final now = DateTime.now().toUtc();
    final model = MeetingAgendaModel.fromEntity(
      agenda.copyWith(
        id: agenda.sessionId,
        updatedAt: now,
      ),
    );

    final writeResult = await firestoreService.setDocument(
      collection: FirestoreCollections.agendas,
      docId: model.sessionId,
      data: model.toJson(),
      merge: false,
    );

    switch (writeResult) {
      case Success<void>():
        // Best-effort activity feed entry for the owning user.
        if (model.ownerId.isNotEmpty) {
          await firestoreService.setDocument(
            collection: FirestoreCollections.userActivities(model.ownerId),
            docId: 'act-agenda-${now.millisecondsSinceEpoch}',
            merge: false,
            data: <String, dynamic>{
              'title': 'Agenda Saved',
              'description': model.title,
              'timestamp': now.toIso8601String(),
              'type': 'meeting',
            },
          );
        }
        return Success<MeetingAgenda>(model);
      case ErrorResult<void>(:final failure):
        return ErrorResult<MeetingAgenda>(failure);
    }
  }

  @override
  Future<Result<void>> deleteAgenda(String sessionId) {
    return firestoreService.deleteDocument(
      collection: FirestoreCollections.agendas,
      docId: sessionId,
    );
  }

  Map<String, dynamic> _normalizeDates(Map<String, dynamic> doc) {
    final normalized = Map<String, dynamic>.from(doc);
    for (final key in const <String>['meetingDate', 'createdAt', 'updatedAt']) {
      final value = normalized[key];
      if (value is Timestamp) {
        normalized[key] = value.toDate().toIso8601String();
      }
    }
    return normalized;
  }
}
