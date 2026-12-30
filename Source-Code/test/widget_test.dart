import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/app/app.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/notification_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';

void main() {
  AppDependencies createTestDependencies({
    UserRole initialRole = UserRole.user,
  }) {
    return AppDependencies.create(
      logger: const AppLogger(enabled: false),
      storage: InMemoryStorageService(),
      notificationService: const NoOpNotificationService(),
      initialRole: initialRole,
      mentorDataSource: const InMemoryMentorLocalDataSource(
        simulatedDelay: Duration.zero,
      ),
      sessionDataSource: const InMemorySessionLocalDataSource(
        simulatedDelay: Duration.zero,
      ),
    );
  }

  testWidgets('renders normal user navigation and switches tabs',
      (tester) async {
    final dependencies = createTestDependencies();
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(MentorioApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Mentorio'), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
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

  testWidgets('switches to separate Admin Portal navigation on Web sidebar',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final dependencies = createTestDependencies();
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(MentorioApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    // Verify User Workspace sidebar is active first.
    expect(find.text('User Workspace'), findsOneWidget);

    // Switch to Admin Portal via sidebar footer button.
    await tester.tap(find.text('Admin Portal'));
    await tester.pumpAndSettle();

    expect(dependencies.roleController.isAdmin, isTrue);
    expect(find.text('Platform Metrics'), findsOneWidget);

    await tester.tap(find.text('Users').first);
    await tester.pumpAndSettle();
    expect(find.text('Users Directory'), findsOneWidget);
  });

  testWidgets('toggles theme mode via app bar action', (tester) async {
    final dependencies = createTestDependencies();
    addTearDown(dependencies.dispose);

    await tester.pumpWidget(MentorioApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    expect(dependencies.themeController.themeMode, ThemeMode.system);
    await tester.tap(find.byTooltip('Toggle theme'));
    await tester.pumpAndSettle();

    expect(dependencies.themeController.themeMode, ThemeMode.dark);
  });
}
