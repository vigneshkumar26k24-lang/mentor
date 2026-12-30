import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/features/mentors/data/models/mentor_model.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/domain/repositories/mentor_repository.dart';

/// Cloud Firestore implementation of [MentorRepository].
class MentorFirestoreRepository implements MentorRepository {
  const MentorFirestoreRepository({
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  Future<Result<List<Mentor>>> getMentors({String? query}) async {
    final result = await firestoreService.getCollection(
      FirestoreCollections.mentors,
    );

    return result.fold(
      onSuccess: (docs) {
        final mentors = docs.map(MentorModel.fromJson).toList();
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
      },
      onFailure: ErrorResult<List<Mentor>>.new,
    );
  }

  /// Creates or updates a mentor document in Cloud Firestore.
  Future<Result<void>> upsertMentor(MentorModel mentor) {
    return firestoreService.setDocument(
      collection: FirestoreCollections.mentors,
      docId: mentor.id,
      data: mentor.toJson(),
    );
  }
}
