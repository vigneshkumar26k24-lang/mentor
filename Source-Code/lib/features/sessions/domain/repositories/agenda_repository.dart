import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';

abstract interface class AgendaRepository {
  /// Fetches the agenda linked to [sessionId], or `null` when none exists yet.
  Future<Result<MeetingAgenda?>> getAgendaForSession(String sessionId);

  /// Lists saved agendas, optionally scoped to [ownerId] for Firestore rules.
  Future<Result<List<MeetingAgenda>>> getAgendas({String? ownerId});

  /// Creates or updates a meeting agenda document.
  Future<Result<MeetingAgenda>> saveAgenda(MeetingAgenda agenda);

  /// Permanently removes the agenda linked to [sessionId].
  Future<Result<void>> deleteAgenda(String sessionId);
}
