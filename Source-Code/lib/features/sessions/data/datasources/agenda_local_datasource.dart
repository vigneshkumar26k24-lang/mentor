import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/features/sessions/data/models/meeting_agenda_model.dart';

abstract interface class AgendaLocalDataSource {
  Future<List<MeetingAgendaModel>> fetchAgendas();
}

class InMemoryAgendaLocalDataSource implements AgendaLocalDataSource {
  const InMemoryAgendaLocalDataSource({
    this.simulatedDelay = AppConstants.simulatedLatency,
  });

  final Duration simulatedDelay;

  @override
  Future<List<MeetingAgendaModel>> fetchAgendas() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final now = DateTime.now();
    final meetingDate = DateTime(now.year, now.month, now.day + 1, 14, 0);

    return <MeetingAgendaModel>[
      MeetingAgendaModel(
        id: 's-1',
        sessionId: 's-1',
        ownerId: 'demo-user',
        mentorId: 'm-1',
        mentorName: 'Priya Nair',
        title: 'Clean Architecture Review',
        meetingDate: meetingDate,
        discussionTopics: const <String>[
          'Feature folder boundaries and dependency direction',
          'Repository fallback strategy between Firestore and demo mode',
          'Error handling with Result and typed Failure classes',
        ],
        goals: const <String>[
          'Confirm the module structure is scalable for upcoming features',
          'Identify two refactors to simplify controller testing',
        ],
        questions: const <String>[
          'When should we split a single ChangeNotifier into smaller controllers?',
          'How do you structure Firestore transaction tests in CI?',
        ],
        notes: 'Share the repository link and test coverage report beforehand.',
        createdAt: now.subtract(const Duration(hours: 6)),
        updatedAt: now.subtract(const Duration(hours: 2)),
      ),
    ];
  }
}
