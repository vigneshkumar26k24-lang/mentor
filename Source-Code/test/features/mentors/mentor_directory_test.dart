import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/data/models/mentor_model.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_repository_impl.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/mentors/presentation/screens/mentor_detail_screen.dart';

MentorsController _createController() {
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
  group('MentorModel', () {
    test('round-trips extended profile, availability, and contact fields', () {
      const mentor = MentorModel(
        id: 'm-9',
        name: 'Elena Rostova',
        role: 'Principal Engineer',
        company: 'SkyTech',
        skills: <String>['Flutter', 'Firebase'],
        rating: 4.9,
        sessionsCompleted: 55,
        isAvailable: true,
        bio: 'Helping teams ship accessible apps.',
        experienceYears: 12,
        availabilitySlots: <String>['Mon • 5:00 PM'],
        email: 'elena@example.com',
        phone: '+1 555 019 9988',
        linkedinUrl: 'https://linkedin.com/in/elena',
        location: 'Toronto, Canada',
        languages: <String>['English', 'French'],
      );

      final parsed = MentorModel.fromJson(mentor.toJson());
      expect(parsed.experienceYears, 12);
      expect(parsed.bio, 'Helping teams ship accessible apps.');
      expect(parsed.availabilitySlots, <String>['Mon • 5:00 PM']);
      expect(parsed.email, 'elena@example.com');
      expect(parsed.phone, '+1 555 019 9988');
      expect(parsed.languages, <String>['English', 'French']);
    });
  });

  group('MentorsController filtering', () {
    test('filters by availability and expertise skill', () async {
      final controller = _createController();
      addTearDown(controller.dispose);

      await controller.loadMentors();
      expect(controller.filteredMentors!.length, 4);

      controller.setAvailableOnly(true);
      expect(controller.filteredMentors!.length, 3);
      expect(
        controller.filteredMentors!.every((mentor) => mentor.isAvailable),
        isTrue,
      );

      controller.setSelectedSkill('Flutter');
      expect(controller.filteredMentors!.length, 1);
      expect(controller.filteredMentors!.first.name, 'Priya Nair');

      controller.clearFilters();
      expect(controller.availableOnly, isFalse);
      expect(controller.selectedSkill, isNull);
    });
  });

  testWidgets('MentorDetailScreen displays profile, expertise, and contact',
      (tester) async {
    final controller = _createController();
    addTearDown(controller.dispose);
    await controller.loadMentors();

    await tester.pumpWidget(
      MaterialApp(
        home: MentorDetailScreen(
          mentorId: 'm-1',
          controller: controller,
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Priya Nair'), findsOneWidget);
    expect(find.text('9 yrs'), findsOneWidget);
    expect(find.text('Areas of Expertise'), findsOneWidget);
    expect(find.text('Flutter'), findsOneWidget);
    expect(find.text('Availability'), findsOneWidget);
    expect(find.text('Contact Information'), findsOneWidget);
    expect(find.text('priya.nair@mentorio.example'), findsOneWidget);
  });
}
