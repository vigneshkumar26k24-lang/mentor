import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/data/repositories/session_repository_impl.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';
import 'package:mentorio/features/sessions/presentation/controllers/meeting_history_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_detail_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_history_screen.dart';

SessionsController _createSessionsController() {
  final repository = SessionRepositoryImpl(
    localDataSource: const InMemorySessionLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
    logger: const AppLogger(enabled: false),
  );
  return SessionsController(
    getSessionsUseCase: GetSessionsUseCase(repository),
    sessionRepository: repository,
  );
}

void main() {
  group('MentorshipSession & model history fields', () {
    test('maps SessionStatus labels including Pending for requested', () {
      expect(SessionStatus.upcoming.label, 'Upcoming');
      expect(SessionStatus.requested.label, 'Pending');
      expect(SessionStatus.completed.label, 'Completed');
      expect(SessionStatus.cancelled.label, 'Cancelled');
    });

    test('round-trips notes, meetingLink, cancellationReason, and updatedAt',
        () {
      final scheduled = DateTime.utc(2026, 12, 20, 14, 0);
      final created = DateTime.utc(2026, 12, 15, 9, 0);
      final updated = DateTime.utc(2026, 12, 18, 16, 30);

      final model = MentorshipSessionModel(
        id: 'h-1',
        mentorId: 'm-1',
        mentorName: 'Priya Nair',
        topic: 'Architecture Retrospective',
        scheduledAt: scheduled,
        durationMinutes: 45,
        status: SessionStatus.cancelled,
        purpose: 'Review refactor outcomes',
        notes: 'Captured follow-up items ahead of time.',
        meetingLink: 'https://meet.mentorio.example/h-1',
        cancellationReason: 'Mentor had a scheduling conflict.',
        createdAt: created,
        updatedAt: updated,
      );

      final parsed = MentorshipSessionModel.fromJson(model.toJson());
      expect(parsed.notes, contains('follow-up items'));
      expect(parsed.meetingLink, 'https://meet.mentorio.example/h-1');
      expect(parsed.cancellationReason, contains('scheduling conflict'));
      expect(parsed.createdAt, created);
      expect(parsed.updatedAt, updated);
      expect(parsed.status, SessionStatus.cancelled);
    });

    test('parses pending and canceled status aliases cleanly', () {
      final base = <String, dynamic>{
        'id': 'alias-1',
        'topic': 'Test',
        'mentorName': 'Mentor',
        'scheduledAt': DateTime.utc(2027, 1, 1).toIso8601String(),
        'durationMinutes': 30,
      };
      expect(
        MentorshipSessionModel.fromJson(<String, dynamic>{
          ...base,
          'status': 'pending',
        }).status,
        SessionStatus.requested,
      );
      expect(
        MentorshipSessionModel.fromJson(<String, dynamic>{
          ...base,
          'status': 'canceled',
        }).status,
        SessionStatus.cancelled,
      );
    });
  });

  group('MeetingHistoryController filtering and sorting', () {
    final now = DateTime(2026, 12, 30, 12, 0);
    final sessions = <MentorshipSession>[
      MentorshipSession(
        id: '1',
        topic: 'Flutter Routing',
        mentorName: 'Priya Nair',
        scheduledAt: now.add(const Duration(days: 2)),
        durationMinutes: 45,
        status: SessionStatus.upcoming,
        purpose: 'Deep dive into go_router shell routes',
      ),
      MentorshipSession(
        id: '2',
        topic: 'SQL Tuning',
        mentorName: 'Arjun Patel',
        scheduledAt: now.add(const Duration(days: 4)),
        durationMinutes: 30,
        status: SessionStatus.requested,
        purpose: 'Optimize query indexes',
      ),
      MentorshipSession(
        id: '3',
        topic: 'Career Growth',
        mentorName: 'Mei-Ling Zhou',
        scheduledAt: now.subtract(const Duration(days: 10)),
        durationMinutes: 60,
        status: SessionStatus.completed,
        notes: 'Discussed staff engineer expectations',
      ),
      MentorshipSession(
        id: '4',
        topic: 'State Debugging',
        mentorName: 'Daniel Brooks',
        scheduledAt: now.subtract(const Duration(days: 40)),
        durationMinutes: 30,
        status: SessionStatus.cancelled,
        cancellationReason: 'Resolved before the call',
      ),
    ];

    test('computes counts across all four statuses', () {
      final controller = MeetingHistoryController();
      addTearDown(controller.dispose);

      final counts = controller.countsByStatus(sessions);
      expect(counts[SessionStatus.upcoming], 1);
      expect(counts[SessionStatus.requested], 1);
      expect(counts[SessionStatus.completed], 1);
      expect(counts[SessionStatus.cancelled], 1);
      expect(
        controller.availableMentors(sessions),
        equals(<String>[
          'Arjun Patel',
          'Daniel Brooks',
          'Mei-Ling Zhou',
          'Priya Nair',
        ]),
      );
    });

    test('searches across notes, purpose, cancellation reason, and status', () {
      final controller = MeetingHistoryController();
      addTearDown(controller.dispose);

      controller.setSearchQuery('staff engineer');
      expect(
        controller.apply(sessions, nowOverride: now).map((s) => s.id),
        equals(<String>['3']),
      );

      controller.setSearchQuery('resolved before');
      expect(
        controller.apply(sessions, nowOverride: now).map((s) => s.id),
        equals(<String>['4']),
      );

      controller.setSearchQuery('pending');
      expect(
        controller.apply(sessions, nowOverride: now).map((s) => s.id),
        equals(<String>['2']),
      );
    });

    test('applies status, mentor, date range, sort, and clearFilters', () {
      final controller = MeetingHistoryController();
      addTearDown(controller.dispose);

      controller.setDateRange(MeetingDateRangeFilter.last30Days);
      expect(
        controller.apply(sessions, nowOverride: now).map((s) => s.id),
        equals(<String>['2', '1', '3']),
      );

      controller.setSortOrder(MeetingHistorySort.oldestFirst);
      expect(
        controller.apply(sessions, nowOverride: now).map((s) => s.id),
        equals(<String>['3', '1', '2']),
      );

      controller.setSortOrder(MeetingHistorySort.mentorAZ);
      expect(
        controller.apply(sessions, nowOverride: now).map((s) => s.id),
        equals(<String>['2', '3', '1']),
      );

      controller.setMentorFilter('Priya Nair');
      expect(
        controller.apply(sessions, nowOverride: now).map((s) => s.id),
        equals(<String>['1']),
      );

      controller.clearFilters();
      expect(controller.hasActiveFilters, isFalse);
      expect(controller.apply(sessions, nowOverride: now), hasLength(4));
    });
  });

  testWidgets('MeetingHistoryScreen shows all statuses, searches, and filters',
      (tester) async {
    final sessionsController = _createSessionsController();
    addTearDown(sessionsController.dispose);

    MentorshipSession? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: MeetingHistoryScreen(
          sessionsController: sessionsController,
          onOpenMeetingDetail: (session) => tapped = session,
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meeting History'), findsWidgets);
    expect(find.text('5 Total Meeting(s)'), findsOneWidget);
    expect(find.text('Upcoming (2)'), findsOneWidget);
    expect(find.text('Pending (1)'), findsOneWidget);
    expect(find.text('Completed (1)'), findsOneWidget);
    expect(find.text('Cancelled (1)'), findsOneWidget);

    await tester.tap(find.text('Cancelled (1)'));
    await tester.pumpAndSettle();
    expect(find.text('State Management Debugging'), findsOneWidget);
    expect(find.text('Clean Architecture Review'), findsNothing);

    await tester.tap(find.text('State Management Debugging'));
    await tester.pumpAndSettle();
    expect(tapped?.id, 's-5');

    await tester.tap(find.text('All (5)'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'PostgreSQL');
    await tester.pumpAndSettle();
    expect(find.text('PostgreSQL Schema Tuning'), findsOneWidget);
    expect(find.text('Clean Architecture Review'), findsNothing);
  });

  testWidgets('MeetingDetailScreen renders completed summary and cancellation info',
      (tester) async {
    final sessionsController = _createSessionsController();
    addTearDown(sessionsController.dispose);
    await sessionsController.loadSessions();

    await tester.pumpWidget(
      MaterialApp(
        home: MeetingDetailScreen(
          sessionId: 's-3',
          sessionsController: sessionsController,
          onBack: () {},
          onBookAgain: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Career Roadmap Check-In'), findsOneWidget);
    expect(find.text('Meeting Summary & Outcomes'), findsOneWidget);
    expect(find.text('https://meet.mentorio.example/s-3-career-roadmap'),
        findsOneWidget);
    expect(find.text('Book Again'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: MeetingDetailScreen(
          sessionId: 's-5',
          sessionsController: sessionsController,
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('State Management Debugging'), findsOneWidget);
    expect(find.text('Cancellation Details'), findsOneWidget);
    expect(
      find.text(
        'Resolved asynchronously before the meeting; rescheduled to the architecture review session.',
      ),
      findsOneWidget,
    );
  });
}
