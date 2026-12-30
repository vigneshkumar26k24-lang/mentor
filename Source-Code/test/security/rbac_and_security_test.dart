import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/app/app.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/notification_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/core/utils/validators.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/notifications/data/datasources/notification_local_datasource.dart';
import 'package:mentorio/features/sessions/data/datasources/agenda_local_datasource.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/tasks/data/datasources/task_local_datasource.dart';

AppDependencies _createDeps({
  UserRole role = UserRole.user,
}) {
  return AppDependencies.create(
    logger: const AppLogger(enabled: false),
    storage: InMemoryStorageService(),
    notificationService: const NoOpNotificationService(),
    initialRole: role,
    initialOnboardingCompleted: true,
    mentorDataSource: const InMemoryMentorLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
    sessionDataSource: const InMemorySessionLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
    agendaDataSource: const InMemoryAgendaLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
    taskDataSource: const InMemoryTaskLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
    notificationDataSource: const InMemoryNotificationLocalDataSource(
      simulatedDelay: Duration.zero,
    ),
  );
}

void main() {
  group('RBAC route protection', () {
    testWidgets('redirects normal users away from admin routes', (tester) async {
      final deps = _createDeps(role: UserRole.user);
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        MentorioApp(
          dependencies: deps,
          initialLocation: AppRoutes.adminDashboard,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Administrator Sign In'), findsOneWidget);
      expect(find.text('Platform Metrics'), findsNothing);
    });

    testWidgets('allows admin role into Admin Portal and renders KPIs',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final deps = _createDeps(role: UserRole.admin);
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        MentorioApp(
          dependencies: deps,
          initialLocation: AppRoutes.adminDashboard,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Portal'), findsOneWidget);
      expect(find.text('Total Users'), findsOneWidget);
      expect(find.text('Total Mentors'), findsOneWidget);
      expect(find.text('Total Meetings'), findsOneWidget);
      expect(find.text('Pending Requests'), findsOneWidget);
      expect(find.text('Completed Sessions'), findsOneWidget);
    });
  });

  group('Input validation hardening', () {
    test('rejects invalid email, weak password, and malformed phone', () {
      expect(Validators.email('not-an-email'), isNotNull);
      expect(Validators.email('user@example.com'), isNull);
      expect(Validators.password('123'), isNotNull);
      expect(Validators.password('strongPass123'), isNull);
      expect(Validators.phone('abc'), isNotNull);
      expect(Validators.phone('+1 555 010 9988'), isNull);
    });
  });

  group('Responsive layouts', () {
    testWidgets('renders mobile home layout without overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final deps = _createDeps(role: UserRole.user);
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        MentorioApp(
          dependencies: deps,
          initialLocation: AppRoutes.home,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('renders desktop user shell with notifications bell',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final deps = _createDeps(role: UserRole.user);
      addTearDown(deps.dispose);

      await tester.pumpWidget(
        MentorioApp(
          dependencies: deps,
          initialLocation: AppRoutes.home,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Notifications'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
