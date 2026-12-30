import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';

/// Repository contract for fetching mentors (implemented in data layer).
abstract interface class MentorRepository {
  Future<Result<List<Mentor>>> getMentors({String? query});
}
