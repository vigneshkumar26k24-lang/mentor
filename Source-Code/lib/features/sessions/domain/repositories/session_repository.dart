import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

abstract interface class SessionRepository {
  Future<Result<List<MentorshipSession>>> getSessions();
}
