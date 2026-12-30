import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/sessions/data/datasources/agenda_local_datasource.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/data/models/meeting_agenda_model.dart';
import 'package:mentorio/features/sessions/data/repositories/agenda_repository_impl.dart';
import 'package:mentorio/features/sessions/data/repositories/session_repository_impl.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';
import 'package:mentorio/features/sessions/domain/usecases/save_agenda_usecase.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_agenda_editor_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_agenda_screen.dart';

class _EmptyAgendaLocalDataSource implements AgendaLocalDataSource {
  const _EmptyAgendaLocalDataSource();

  @override
  Future<List<MeetingAgendaModel>> fetchAgendas() async {
    return <MeetingAgendaModel>[];
  }
}

(AgendaController, SessionsController) _createControllers({
  bool seedAgenda = true,
}) {
  const logger = AppLogger(enabled: false);
  final agendaRepo = AgendaRepositoryImpl(
    localDataSource: seedAgenda
        ? const InMemoryAgendaLocalDataSource(simulatedDelay: Duration.zero)
        : const _EmptyAgendaLocalDataSource(),
    logger: logger,
  );
  final sessionRepo = SessionRepositoryImpl(
    localDataSource: const InMemorySessionLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
    logger: logger,
  );
  return (
    AgendaController(
      agendaRepository: agendaRepo,
      saveAgendaUseCase: SaveAgendaUseCase(agendaRepo),
    ),
    SessionsController(
      getSessionsUseCase: GetSessionsUseCase(sessionRepo),
      sessionRepository: sessionRepo,
    ),
  );
}

void main() {
  group('MeetingAgendaModel', () {
    test('round-trips topics, goals, questions, and timestamps', () {
      final created = DateTime.utc(2026, 12, 30, 9, 0);
      final updated = DateTime.utc(2026, 12, 30, 11, 30);
      final meetingDate = DateTime.utc(2027, 1, 5, 14, 0);

      final model = MeetingAgendaModel(
        id: 's-1',
        sessionId: 's-1',
        ownerId: 'u-1',
        mentorId: 'm-1',
        mentorName: 'Priya Nair',
        title: 'Architecture Review',
        meetingDate: meetingDate,
        discussionTopics: const <String>['Routing', 'State management'],
        goals: const <String>['Finalize module boundaries'],
        questions: const <String>['How to handle offline sync?'],
        notes: 'Bring diagram PDF',
        createdAt: created,
        updatedAt: updated,
      );

      final parsed = MeetingAgendaModel.fromJson(model.toJson());
      expect(parsed.sessionId, 's-1');
      expect(parsed.ownerId, 'u-1');
      expect(parsed.mentorId, 'm-1');
      expect(parsed.discussionTopics, hasLength(2));
      expect(parsed.goals, equals(<String>['Finalize module boundaries']));
      expect(parsed.questions, equals(<String>['How to handle offline sync?']));
      expect(parsed.notes, 'Bring diagram PDF');
      expect(parsed.itemCount, 4);
      expect(parsed.createdAt, created);
      expect(parsed.updatedAt, updated);
    });
  });

  group('SaveAgendaUseCase & AgendaController', () {
    test('rejects an empty agenda with ValidationFailure', () async {
      final repo = AgendaRepositoryImpl(
        localDataSource: const _EmptyAgendaLocalDataSource(),
        logger: const AppLogger(enabled: false),
      );
      final useCase = SaveAgendaUseCase(repo);
      final now = DateTime.utc(2026, 12, 30, 12, 0);

      final result = await useCase(
        MeetingAgenda(
          id: 's-2',
          sessionId: 's-2',
          ownerId: 'u-1',
          title: 'Empty Agenda',
          discussionTopics: const <String>['   '],
          goals: const <String>[],
          questions: const <String>[],
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(result, isA<ErrorResult<MeetingAgenda>>());
      expect(
        (result as ErrorResult<MeetingAgenda>).failure,
        isA<ValidationFailure>(),
      );
    });

    test('creates, edits, caches, and deletes an agenda', () async {
      final (agendaController, sessionsController) =
          _createControllers(seedAgenda: false);
      addTearDown(agendaController.dispose);
      addTearDown(sessionsController.dispose);

      final now = DateTime.utc(2026, 12, 30, 12, 0);
      final created = await agendaController.saveAgenda(
        MeetingAgenda(
          id: 's-2',
          sessionId: 's-2',
          ownerId: 'u-1',
          mentorName: 'Daniel Brooks',
          title: 'Design System Sync',
          discussionTopics: const <String>['  Color tokens  '],
          goals: const <String>['Align contrast ratios'],
          questions: const <String>['Which font scale works best?'],
          createdAt: now,
          updatedAt: now,
        ),
      );

      expect(created, isNotNull);
      expect(created!.discussionTopics, equals(<String>['Color tokens']));
      expect(agendaController.hasAgenda('s-2'), isTrue);

      final edited = await agendaController.saveAgenda(
        created.copyWith(
          discussionTopics: const <String>['Color tokens', 'Spacing scale'],
        ),
      );
      expect(edited!.discussionTopics, hasLength(2));
      expect(agendaController.agendaForSession('s-2')!.itemCount, 4);

      final deleteResult = await agendaController.deleteAgenda('s-2');
      expect(deleteResult, isA<Success<void>>());
      expect(agendaController.hasAgenda('s-2'), isFalse);
    });
  });

  testWidgets('MeetingAgendaScreen renders seeded agenda details',
      (tester) async {
    final (agendaController, sessionsController) = _createControllers();
    addTearDown(agendaController.dispose);
    addTearDown(sessionsController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: MeetingAgendaScreen(
          sessionId: 's-1',
          agendaController: agendaController,
          sessionsController: sessionsController,
          onBack: () {},
          onEditAgenda: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Clean Architecture Review'), findsOneWidget);
    expect(find.text('Discussion Topics'), findsOneWidget);
    expect(
      find.text('Feature folder boundaries and dependency direction'),
      findsOneWidget,
    );
    expect(find.text('Meeting Goals'), findsOneWidget);
    expect(find.text('Questions to Ask'), findsOneWidget);
    expect(find.text('Edit Agenda'), findsOneWidget);
  });

  testWidgets('MeetingAgendaEditorScreen adds items and saves a new agenda',
      (tester) async {
    final (agendaController, sessionsController) =
        _createControllers(seedAgenda: false);
    addTearDown(agendaController.dispose);
    addTearDown(sessionsController.dispose);

    MeetingAgenda? savedAgenda;
    await tester.pumpWidget(
      MaterialApp(
        home: MeetingAgendaEditorScreen(
          sessionId: 's-2',
          ownerId: 'demo-user',
          agendaController: agendaController,
          sessionsController: sessionsController,
          onCancel: () {},
          onSaved: (agenda) => savedAgenda = agenda,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create Meeting Agenda'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Add a discussion topic'),
      'Material 3 typography hierarchy',
    );
    await tester.tap(find.text('Add Topic'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Add a meeting goal'),
      'Approve accessible color palette',
    );
    await tester.tap(find.text('Add Goal'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add a question'));
    await tester.enterText(
      find.widgetWithText(TextField, 'Add a question'),
      'Should we increase button padding on tablets?',
    );

    // Deliberately leave question text un-added to verify auto-commit on save.
    await tester.ensureVisible(find.text('Save Agenda'));
    await tester.tap(find.text('Save Agenda'));
    await tester.pumpAndSettle();

    expect(savedAgenda, isNotNull);
    expect(
      savedAgenda!.discussionTopics,
      equals(<String>['Material 3 typography hierarchy']),
    );
    expect(
      savedAgenda!.goals,
      equals(<String>['Approve accessible color palette']),
    );
    expect(
      savedAgenda!.questions,
      equals(<String>['Should we increase button padding on tablets?']),
    );
  });
}
