import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/repositories/agenda_repository.dart';

/// Validates, normalizes, and persists a [MeetingAgenda].
class SaveAgendaUseCase {
  const SaveAgendaUseCase(this._repository);

  static const int maxItemsPerSection = 20;
  static const int maxItemLength = 240;
  static const int maxNotesLength = 1000;

  final AgendaRepository _repository;

  Future<Result<MeetingAgenda>> call(MeetingAgenda agenda) async {
    final sessionId = agenda.sessionId.trim();
    if (sessionId.isEmpty) {
      return const ErrorResult<MeetingAgenda>(
        ValidationFailure(message: 'A valid meeting session is required.'),
      );
    }

    final ownerId = agenda.ownerId.trim();
    if (ownerId.isEmpty) {
      return const ErrorResult<MeetingAgenda>(
        ValidationFailure(message: 'Please sign in to save a meeting agenda.'),
      );
    }

    final topics = _normalizeItems(agenda.discussionTopics);
    final goals = _normalizeItems(agenda.goals);
    final questions = _normalizeItems(agenda.questions);
    final notes = agenda.notes.trim();

    if (topics.length > maxItemsPerSection ||
        goals.length > maxItemsPerSection ||
        questions.length > maxItemsPerSection) {
      return const ErrorResult<MeetingAgenda>(
        ValidationFailure(
          message:
              'Each section can contain at most $maxItemsPerSection items.',
        ),
      );
    }

    final oversized = <String>[...topics, ...goals, ...questions]
        .any((item) => item.length > maxItemLength);
    if (oversized) {
      return const ErrorResult<MeetingAgenda>(
        ValidationFailure(
          message: 'Agenda items must be $maxItemLength characters or fewer.',
        ),
      );
    }

    if (notes.length > maxNotesLength) {
      return const ErrorResult<MeetingAgenda>(
        ValidationFailure(
          message:
              'Additional notes must be $maxNotesLength characters or fewer.',
        ),
      );
    }

    if (topics.isEmpty && goals.isEmpty && questions.isEmpty) {
      return const ErrorResult<MeetingAgenda>(
        ValidationFailure(
          message:
              'Add at least one discussion topic, goal, or question before saving.',
        ),
      );
    }

    final title = agenda.title.trim().isEmpty
        ? 'Meeting Agenda'
        : agenda.title.trim();

    final normalized = agenda.copyWith(
      id: sessionId,
      sessionId: sessionId,
      ownerId: ownerId,
      title: title,
      discussionTopics: topics,
      goals: goals,
      questions: questions,
      notes: notes,
    );

    return _repository.saveAgenda(normalized);
  }

  List<String> _normalizeItems(List<String> items) {
    return items
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
  }
}
