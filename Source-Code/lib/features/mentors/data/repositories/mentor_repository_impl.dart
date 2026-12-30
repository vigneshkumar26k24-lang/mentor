import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/domain/repositories/mentor_repository.dart';

class MentorRepositoryImpl implements MentorRepository {
  const MentorRepositoryImpl({
    required this.localDataSource,
    required this.logger,
  });

  final MentorLocalDataSource localDataSource;
  final LoggerService logger;

  @override
  Future<Result<List<Mentor>>> getMentors({String? query}) async {
    try {
      final mentors = await localDataSource.fetchMentors();
      final trimmedQuery = query?.trim().toLowerCase() ?? '';
      if (trimmedQuery.isEmpty) {
        return Success<List<Mentor>>(mentors);
      }

      final filtered = mentors.where((mentor) {
        final matchesName = mentor.name.toLowerCase().contains(trimmedQuery);
        final matchesRole = mentor.role.toLowerCase().contains(trimmedQuery);
        final matchesCompany =
            mentor.company.toLowerCase().contains(trimmedQuery);
        final matchesSkill = mentor.skills
            .any((skill) => skill.toLowerCase().contains(trimmedQuery));
        return matchesName || matchesRole || matchesCompany || matchesSkill;
      }).toList();

      return Success<List<Mentor>>(filtered);
    } on Exception catch (error, stackTrace) {
      logger.error(
        'Failed to load mentors',
        tag: 'MentorRepository',
        error: error,
        stackTrace: stackTrace,
      );
      return const ErrorResult<List<Mentor>>(CacheFailure());
    }
  }
}
