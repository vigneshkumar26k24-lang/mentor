import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/profile/data/models/user_profile_model.dart';
import 'package:mentorio/features/profile/presentation/controllers/profile_controller.dart';
import 'package:mentorio/features/profile/presentation/screens/edit_profile_screen.dart';

ProfileController _createProfileController() {
  const logger = AppLogger(enabled: false);
  final firebase = FirebaseService(logger: logger);
  final roleController = UserRoleController(storage: InMemoryStorageService());
  final authController = AuthController(
    logger: logger,
    firebaseService: firebase,
    roleController: roleController,
  );
  return ProfileController(
    logger: logger,
    firebaseService: firebase,
    authController: authController,
  );
}

void main() {
  group('UserProfileModel update serialization', () {
    test('omits role and isAdmin from toUpdateFirestoreJson()', () {
      const model = UserProfileModel(
        id: 'u-1',
        name: '  Maya Rao  ',
        email: 'maya@example.com',
        phone: '+91 98765 43210',
        role: 'admin',
        bio: 'Building accessible Flutter apps.',
        location: 'Chennai, India',
        careerInterests: <String>['Flutter', 'UX Design'],
        educationDegree: 'M.Sc. Computer Science',
        educationInstitution: 'City University',
        employmentTitle: 'Senior Engineer',
        employmentCompany: 'Acme Corp',
      );

      final update = model.toUpdateFirestoreJson();
      expect(update.containsKey('role'), isFalse);
      expect(update.containsKey('isAdmin'), isFalse);
      expect(update.containsKey('uid'), isFalse);
      expect(update['displayName'], 'Maya Rao');
      expect(update['location'], 'Chennai, India');
      expect(update['careerInterests'], <String>['Flutter', 'UX Design']);
      expect(update['educationDegree'], 'M.Sc. Computer Science');
      expect(update['employmentCompany'], 'Acme Corp');
    });
  });

  group('ProfileController', () {
    test('validates photo file type and size limits', () {
      expect(
        ProfileController.validatePhoto(Uint8List(0), 'avatar.png'),
        isNotNull,
      );
      expect(
        ProfileController.validatePhoto(Uint8List(10), 'resume.pdf'),
        isNotNull,
      );
      expect(
        ProfileController.validatePhoto(
          Uint8List(ProfileController.maxAvatarBytes),
          'big.jpg',
        ),
        isNotNull,
      );
      expect(
        ProfileController.validatePhoto(Uint8List(64), 'photo.webp'),
        isNull,
      );
    });

    test('saves edited profile fields in demo mode', () async {
      final controller = _createProfileController();
      addTearDown(controller.dispose);

      final updated = controller.profile.copyWith(
        name: 'Maya Rao',
        phone: '+91 98765 43210',
        location: 'Chennai, India',
        careerInterests: <String>['AI Systems', 'Leadership'],
        educationDegree: 'B.E. CS',
        employmentTitle: 'Tech Lead',
      );

      final result = await controller.saveProfile(updatedProfile: updated);
      expect(result, isA<Success<UserProfileModel>>());
      expect(controller.profile.name, 'Maya Rao');
      expect(controller.profile.location, 'Chennai, India');
      expect(controller.profile.careerInterests, <String>['AI Systems', 'Leadership']);
      expect(controller.profile.educationDegree, 'B.E. CS');
      expect(controller.profile.employmentTitle, 'Tech Lead');
    });
  });

  testWidgets('EditProfileScreen edits fields, interests, and saves changes',
      (tester) async {
    final controller = _createProfileController();
    addTearDown(controller.dispose);
    var saved = false;

    await tester.pumpWidget(
      MaterialApp(
        home: EditProfileScreen(
          profileController: controller,
          onSaved: () => saved = true,
          onCancel: () {},
        ),
      ),
    );

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Profile Photo'), findsOneWidget);
    expect(find.text('Contact Details'), findsOneWidget);
    expect(find.text('Career Interests'), findsOneWidget);
    expect(find.text('Education & Employment'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name'),
      'Maya Rao',
    );
    await tester.ensureVisible(find.text('Save Changes'));
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(saved, isTrue);
    expect(controller.profile.name, 'Maya Rao');
  });
}
