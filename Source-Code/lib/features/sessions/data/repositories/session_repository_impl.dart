import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';

class SessionRepositoryImpl implements SessionRepository {
  const SessionRepositoryImpl({
    required this.localDataSource,
    required this.logger,
  });

  final SessionLocalDataSource localDataSource;
  final LoggerService logger;

  @override
  Future<Result<List<MentorshipSession>>> getSessions() async {
    try {
      final sessions = await localDataSource.fetchSessions();
      return Success<List<MentorshipSession>>(sessions);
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
}
