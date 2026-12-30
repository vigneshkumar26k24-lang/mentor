import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/domain/repositories/mentor_repository.dart';

/// Use case that retrieves mentors optionally filtered by search query.
class GetMentorsUseCase {
  const GetMentorsUseCase(this._repository);

  final MentorRepository _repository;

  Future<Result<List<Mentor>>> call({String? query}) {
    return _repository.getMentors(query: query);
  }
}
