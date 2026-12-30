import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';

class GetSessionsUseCase {
  const GetSessionsUseCase(this._repository);

  final SessionRepository _repository;

  Future<Result<List<MentorshipSession>>> call({String? menteeId}) {
    return _repository.getSessions(menteeId: menteeId);
  }
}
