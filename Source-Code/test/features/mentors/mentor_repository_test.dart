import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_repository_impl.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';

void main() {
  group('MentorRepositoryImpl', () {
    late MentorRepositoryImpl repository;

    setUp(() {
      repository = const MentorRepositoryImpl(
        localDataSource: InMemoryMentorLocalDataSource(
          simulatedDelay: Duration.zero,
        ),
        logger: AppLogger(enabled: false),
      );
    });

    test('returns all seeded mentors when query is empty', () async {
      final result = await repository.getMentors();
      expect(result, isA<Success<List<Mentor>>>());

      final mentors = (result as Success<List<Mentor>>).data;
      expect(mentors, isNotEmpty);
      expect(mentors.length, 4);
    });

    test('filters mentors by skill case-insensitively', () async {
      final result = await repository.getMentors(query: 'flutter');
      final mentors = (result as Success<List<Mentor>>).data;

      expect(mentors.length, 1);
      expect(mentors.first.name, 'Priya Nair');
    });

    test('returns empty list when no mentor matches query', () async {
      final result = await repository.getMentors(query: 'quantum-knitting');
      final mentors = (result as Success<List<Mentor>>).data;

      expect(mentors, isEmpty);
    });
  });
}
