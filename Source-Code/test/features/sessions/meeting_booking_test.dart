import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_repository_impl.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/data/repositories/session_repository_impl.dart';
import 'package:mentorio/features/sessions/domain/entities/booking_request.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/usecases/book_meeting_usecase.dart';
import 'package:mentorio/features/sessions/presentation/controllers/booking_controller.dart';
import 'package:mentorio/features/sessions/presentation/screens/book_meeting_screen.dart';

class _EmptySessionLocalDataSource implements SessionLocalDataSource {
  const _EmptySessionLocalDataSource();

  @override
  Future<List<MentorshipSessionModel>> fetchSessions() async {
    return <MentorshipSessionModel>[];
  }
}

SessionRepositoryImpl _createEmptyRepository() {
  return SessionRepositoryImpl(
    localDataSource: const _EmptySessionLocalDataSource(),
    logger: const AppLogger(enabled: false),
  );
}

MentorsController _createMentorsController() {
  const repository = MentorRepositoryImpl(
    localDataSource: InMemoryMentorLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
    logger: AppLogger(enabled: false),
  );
  return MentorsController(
    getMentorsUseCase: const GetMentorsUseCase(repository),
  );
}

void main() {
  group('BookingSlotUtils', () {
    test('normalizes block starts to 30-minute UTC boundaries', () {
      final time = DateTime.utc(2027, 1, 10, 14, 47);
      final normalized = BookingSlotUtils.normalizeBlockStartUtc(time);
      expect(normalized, DateTime.utc(2027, 1, 10, 14, 30));
    });

    test('allocates two 30-minute blocks for 45- and 60-minute meetings', () {
      final start = DateTime.utc(2027, 1, 10, 10, 0);
      expect(BookingSlotUtils.slotIdsFor('m-1', start, 30), hasLength(1));
      expect(BookingSlotUtils.slotIdsFor('m-1', start, 45), hasLength(2));
      expect(BookingSlotUtils.slotIdsFor('m-1', start, 60), hasLength(2));
      expect(
        BookingSlotUtils.slotIdsFor('m-1', start, 45),
        equals(<String>['m-1_20270110_1000', 'm-1_20270110_1030']),
      );
    });

    test('detects overlapping intervals across different durations', () {
      final tenAm = DateTime.utc(2027, 1, 10, 10, 0);
      final tenThirty = DateTime.utc(2027, 1, 10, 10, 30);
      final elevenAm = DateTime.utc(2027, 1, 10, 11, 0);

      expect(BookingSlotUtils.hasOverlap(tenAm, 60, tenThirty, 30), isTrue);
      expect(BookingSlotUtils.hasOverlap(tenAm, 45, tenThirty, 30), isTrue);
      expect(BookingSlotUtils.hasOverlap(tenAm, 60, elevenAm, 30), isFalse);
    });
  });

  group('MentorshipSessionModel', () {
    test('round-trips booking metadata and requested status', () {
      final scheduled = DateTime.utc(2027, 1, 12, 15, 0);
      final created = DateTime.utc(2026, 12, 30, 12, 0);
      final model = MentorshipSessionModel(
        id: 'req-42',
        mentorId: 'm-1',
        menteeId: 'u-7',
        mentorName: 'Priya Nair',
        topic: 'Review state architecture',
        purpose: 'Review state architecture and clean folder boundaries.',
        scheduledAt: scheduled,
        durationMinutes: 45,
        status: SessionStatus.requested,
        slotIds: BookingSlotUtils.slotIdsFor('m-1', scheduled, 45),
        createdAt: created,
      );

      final parsed = MentorshipSessionModel.fromJson(model.toJson());
      expect(parsed.mentorId, 'm-1');
      expect(parsed.menteeId, 'u-7');
      expect(parsed.status, SessionStatus.requested);
      expect(parsed.purpose, contains('clean folder boundaries'));
      expect(parsed.slotIds, hasLength(2));
      expect(parsed.createdAt, created);
      expect(parsed.blocksAvailability, isTrue);
    });
  });

  group('BookMeetingUseCase & conflict prevention', () {
    test('rejects invalid purpose or past start time', () async {
      final repository = _createEmptyRepository();
      final useCase = BookMeetingUseCase(repository);
      final now = DateTime(2027, 1, 10, 12, 0);

      final shortPurpose = await useCase(
        BookingRequest(
          mentorId: 'm-1',
          mentorName: 'Priya Nair',
          menteeId: 'u-1',
          scheduledAt: now.add(const Duration(days: 1)),
          durationMinutes: 30,
          purpose: 'Hi',
        ),
        nowOverride: now,
      );
      expect(shortPurpose, isA<ErrorResult<MentorshipSession>>());
      expect(
        (shortPurpose as ErrorResult<MentorshipSession>).failure,
        isA<ValidationFailure>(),
      );

      final pastTime = await useCase(
        BookingRequest(
          mentorId: 'm-1',
          mentorName: 'Priya Nair',
          menteeId: 'u-1',
          scheduledAt: now.subtract(const Duration(hours: 1)),
          durationMinutes: 30,
          purpose: 'Discuss career roadmap',
        ),
        nowOverride: now,
      );
      expect(pastTime, isA<ErrorResult<MentorshipSession>>());
      expect(
        (pastTime as ErrorResult<MentorshipSession>).failure,
        isA<ValidationFailure>(),
      );
    });

    test('prevents duplicate and overlapping bookings for the same mentor',
        () async {
      final repository = _createEmptyRepository();
      final useCase = BookMeetingUseCase(repository);
      final now = DateTime(2027, 1, 10, 8, 0);
      final tenAm = DateTime(2027, 1, 11, 10, 0);
      final tenThirty = DateTime(2027, 1, 11, 10, 30);

      final first = await useCase(
        BookingRequest(
          mentorId: 'm-1',
          mentorName: 'Priya Nair',
          menteeId: 'u-1',
          scheduledAt: tenAm,
          durationMinutes: 60,
          purpose: 'Architecture deep dive session',
        ),
        nowOverride: now,
      );
      expect(first, isA<Success<MentorshipSession>>());

      // Exact same slot must fail with ConflictFailure.
      final duplicate = await useCase(
        BookingRequest(
          mentorId: 'm-1',
          mentorName: 'Priya Nair',
          menteeId: 'u-2',
          scheduledAt: tenAm,
          durationMinutes: 30,
          purpose: 'Portfolio feedback session',
        ),
        nowOverride: now,
      );
      expect(duplicate, isA<ErrorResult<MentorshipSession>>());
      expect(
        (duplicate as ErrorResult<MentorshipSession>).failure,
        isA<ConflictFailure>(),
      );

      // Overlapping 10:30 slot for same mentor must also fail.
      final overlap = await useCase(
        BookingRequest(
          mentorId: 'm-1',
          mentorName: 'Priya Nair',
          menteeId: 'u-2',
          scheduledAt: tenThirty,
          durationMinutes: 30,
          purpose: 'State management Q&A',
        ),
        nowOverride: now,
      );
      expect(overlap, isA<ErrorResult<MentorshipSession>>());
      expect(
        (overlap as ErrorResult<MentorshipSession>).failure,
        isA<ConflictFailure>(),
      );

      // Same time with a DIFFERENT mentor is allowed.
      final otherMentor = await useCase(
        BookingRequest(
          mentorId: 'm-2',
          mentorName: 'Daniel Brooks',
          menteeId: 'u-2',
          scheduledAt: tenAm,
          durationMinutes: 30,
          purpose: 'Material 3 accessibility review',
        ),
        nowOverride: now,
      );
      expect(otherMentor, isA<Success<MentorshipSession>>());
    });

    test('releases the time slot after a meeting is cancelled', () async {
      final repository = _createEmptyRepository();
      final useCase = BookMeetingUseCase(repository);
      final now = DateTime(2027, 1, 10, 8, 0);
      final slot = DateTime(2027, 1, 11, 15, 0);

      final first = await useCase(
        BookingRequest(
          mentorId: 'm-1',
          mentorName: 'Priya Nair',
          menteeId: 'u-1',
          scheduledAt: slot,
          durationMinutes: 30,
          purpose: 'Initial project kickoff meeting',
        ),
        nowOverride: now,
      );
      final session = (first as Success<MentorshipSession>).data;

      await repository.cancelSession(session);

      final rebooked = await useCase(
        BookingRequest(
          mentorId: 'm-1',
          mentorName: 'Priya Nair',
          menteeId: 'u-2',
          scheduledAt: slot,
          durationMinutes: 30,
          purpose: 'Rebooked slot after cancellation',
        ),
        nowOverride: now,
      );
      expect(rebooked, isA<Success<MentorshipSession>>());
    });
  });

  group('BookingController', () {
    test('clears selected slot when switching duration causes an overlap',
        () async {
      final repository = _createEmptyRepository();
      final useCase = BookMeetingUseCase(repository);
      final mentorsController = _createMentorsController();
      addTearDown(mentorsController.dispose);
      await mentorsController.loadMentors();
      final mentor = mentorsController.mentors!.first;

      final targetDate = DateTime.now().add(const Duration(days: 2));
      final existingStart =
          DateTime(targetDate.year, targetDate.month, targetDate.day, 10, 30);
      await useCase(
        BookingRequest(
          mentorId: mentor.id,
          mentorName: mentor.name,
          menteeId: 'u-other',
          scheduledAt: existingStart,
          durationMinutes: 30,
          purpose: 'Existing reservation',
        ),
      );

      final bookingController = BookingController(
        sessionRepository: repository,
        bookMeetingUseCase: useCase,
      );
      addTearDown(bookingController.dispose);

      await bookingController.prepareBooking(
        initialMentor: mentor,
        initialDate: targetDate,
      );

      final tenAm =
          DateTime(targetDate.year, targetDate.month, targetDate.day, 10, 0);
      expect(bookingController.isSlotConflicting(existingStart), isTrue);
      expect(bookingController.isSlotConflicting(tenAm), isFalse);

      bookingController.selectTimeSlot(tenAm);
      expect(bookingController.selectedTimeSlot, tenAm);

      // Expanding to 45 min overlaps 10:30, so selection must be cleared.
      bookingController.selectDuration(45);
      expect(bookingController.selectedTimeSlot, isNull);
      expect(bookingController.slotNotice, isNotNull);
    });
  });

  testWidgets('BookMeetingScreen lets users book and disables booked slots',
      (tester) async {
    final repository = _createEmptyRepository();
    final useCase = BookMeetingUseCase(repository);
    final mentorsController = _createMentorsController();
    final bookingController = BookingController(
      sessionRepository: repository,
      bookMeetingUseCase: useCase,
    );
    addTearDown(mentorsController.dispose);
    addTearDown(bookingController.dispose);

    String? bookedId;
    await tester.pumpWidget(
      MaterialApp(
        home: BookMeetingScreen(
          bookingController: bookingController,
          mentorsController: mentorsController,
          menteeId: 'u-1',
          initialMentorId: 'm-1',
          onBack: () {},
          onBooked: (id) => bookedId = id,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Request a Meeting'), findsOneWidget);
    expect(find.text('1. Choose a Mentor'), findsOneWidget);
    expect(find.text('2. Select Date'), findsOneWidget);
    expect(find.text('3. Select Time & Duration'), findsOneWidget);
    expect(find.text('4. Meeting Purpose'), findsOneWidget);

    await tester.tap(find.text('10:00 AM'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField),
      'Discuss Flutter architecture and testing strategy.',
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Request Meeting'));
    await tester.tap(find.text('Request Meeting'));
    await tester.pumpAndSettle();

    expect(bookedId, isNotNull);
    expect(find.text('10:00 AM (Booked)'), findsOneWidget);
  });
}
