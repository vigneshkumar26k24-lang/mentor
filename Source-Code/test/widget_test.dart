import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/app/app.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/notification_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';

void main() {
  AppDependencies createTestDependencies({
    UserRole initialRole = UserRole.user,
    bool initialOnboardingCompleted = false,
  }) {
    return AppDependencies.create(
      logger: const AppLogger(enabled: false),
      storage: InMemoryStorageService(),
      notificationService: const NoOpNotificationService(),
      initialRole: initialRole,
      initialOnboardingCompleted: initialOnboardingCompleted,
      mentorDataSource: const InMemoryMentorLocalDataSource(
        simulatedDelay: Duration.zero,
      ),
      sessionDataSource: const InMemorySessionLocalDataSource(
        simulatedDelay: Duration.zero,
      ),
    );
  }

  testWidgets('renders splash and routes to onboarding on first visit',
      (tester) async {
    final dependencies = createTestDependencies();
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(MentorioApp(dependencies: dependencies));
    await tester.pump();
    expect(find.text('Mentorio'), findsOneWidget);

    await tester.tap(find.text('Tap to continue'));
    await tester.pumpAndSettle();

    expect(find.text('Connect With Trusted Mentors'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
  });

  testWidgets('renders normal user navigation and switches tabs',
      (tester) async {
    final dependencies = createTestDependencies(
      initialOnboardingCompleted: true,
    );
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(
      MentorioApp(
        dependencies: dependencies,
        initialLocation: AppRoutes.home,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Overview'), findsOneWidget);
    expect(find.text('Upcoming Mentor Meetings'), findsOneWidget);
    expect(find.text('Pending Tasks'), findsOneWidget);
    expect(find.text('Completed Meetings'), findsOneWidget);
    expect(find.text('Recent Activities'), findsOneWidget);
    expect(find.text('Weekly Learning Hours'), findsOneWidget);

    await tester.tap(find.text('Mentors').first);
    await tester.pumpAndSettle();
    expect(find.text('Discover Mentors'), findsOneWidget);
    expect(find.text('Priya Nair'), findsOneWidget);

    await tester.tap(find.text('Sessions').first);
    await tester.pumpAndSettle();
    expect(find.text('Your Sessions'), findsOneWidget);
    expect(find.text('Clean Architecture Review'), findsOneWidget);
  });

  testWidgets('provides a separate Admin Portal login screen',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dependencies = createTestDependencies(
      initialOnboardingCompleted: true,
    );
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(
      MentorioApp(
        dependencies: dependencies,
        initialLocation: AppRoutes.adminLogin,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Administrator Sign In'), findsOneWidget);
    expect(find.text('Not an administrator? User Login'), findsOneWidget);
  });

  testWidgets('signs out from the user shell to the sign-in options',
      (tester) async {
    final dependencies = createTestDependencies(
      initialOnboardingCompleted: true,
    );
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(
      MentorioApp(
        dependencies: dependencies,
        initialLocation: AppRoutes.home,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Sign out').first);
    await tester.pumpAndSettle();

    expect(find.text('Choose how you would like to sign in.'), findsOneWidget);
  });

  testWidgets('toggles theme mode via app bar action', (tester) async {
    final dependencies = createTestDependencies(
      initialOnboardingCompleted: true,
    );
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(
      MentorioApp(
        dependencies: dependencies,
        initialLocation: AppRoutes.home,
      ),
    );
    await tester.pumpAndSettle();

    expect(dependencies.themeController.themeMode, ThemeMode.system);
    await tester.tap(find.byTooltip('Toggle theme'));
    await tester.pumpAndSettle();

    expect(dependencies.themeController.themeMode, ThemeMode.dark);
  });
}
