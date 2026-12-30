import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/app/app_shell_page.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_mentors_screen.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_reports_screen.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_sessions_screen.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_users_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/admin_login_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/auth_entry_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/login_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/register_screen.dart';
import 'package:mentorio/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/home/presentation/screens/home_screen.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/mentors/presentation/screens/mentor_detail_screen.dart';
import 'package:mentorio/features/mentors/presentation/screens/mentors_screen.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:mentorio/features/notifications/presentation/screens/notifications_screen.dart';
import 'package:mentorio/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:mentorio/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:mentorio/features/onboarding/presentation/screens/splash_screen.dart';
import 'package:mentorio/features/profile/presentation/controllers/profile_controller.dart';
import 'package:mentorio/features/profile/presentation/screens/edit_profile_screen.dart';
import 'package:mentorio/features/profile/presentation/screens/profile_screen.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/booking_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/screens/book_meeting_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_agenda_editor_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_agenda_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_detail_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/meeting_history_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/sessions_screen.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';
import 'package:mentorio/features/settings/presentation/screens/settings_screen.dart';
import 'package:mentorio/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:mentorio/features/tasks/presentation/screens/tasks_screen.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:provider/provider.dart';

/// Role-aware declarative router powered by `go_router`.
///
/// Entry flow:
/// - `/splash` -> `/onboarding` (first visit) -> `/sign-in` (choose role)
/// - `/login` (Normal User) and `/admin-login` (Administrator) are separate
///   Firebase Auth experiences; `/register` creates normal user accounts only.
///
/// Separate role shells:
/// - **Normal User**: `/`, `/mentors`, `/sessions`, `/profile`, `/settings`
/// - **Admin Portal**: `/admin`, `/admin/users`, `/admin/mentors`,
///   `/admin/sessions`, `/admin/settings`
abstract final class AppRouter {
  static GoRouter createRouter({
    required UserRoleController roleController,
    required AuthController authController,
    String? initialLocation,
  }) {
    return GoRouter(
      initialLocation: initialLocation ?? AppRoutes.splash,
      refreshListenable: Listenable.merge(<Listenable>[
        roleController,
        authController,
      ]),
      redirect: (context, state) {
        final location = state.matchedLocation;

        // Public entry screens are accessible regardless of active role.
        if (AppRoutes.isPublicRoute(location)) {
          return null;
        }

        if (!authController.isAuthenticated) {
          return AppRoutes.authEntry;
        }

        final isAdminLocation = AppRoutes.isAdminRoute(location);
        if (roleController.isAdmin && !isAdminLocation) {
          return AppRoutes.adminDashboard;
        }
        if (!roleController.isAdmin && isAdminLocation) {
          return AppRoutes.adminLogin;
        }
        return null;
      },
      routes: <RouteBase>[
        // --- Public entry flow ---
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) {
            final auth = context.read<AuthController>();
            return SplashScreen(
              onboardingController: context.read<OnboardingController>(),
              hasPersistedSession: auth.hasPersistedSession,
              onContinueToApp: () => context.go(
                roleController.isAdmin
                    ? AppRoutes.adminDashboard
                    : AppRoutes.home,
              ),
              onContinueToOnboarding: () => context.go(AppRoutes.onboarding),
              onContinueToLogin: () => context.go(AppRoutes.authEntry),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (context, state) {
            return OnboardingScreen(
              onboardingController: context.read<OnboardingController>(),
              onGetStarted: () => context.go(AppRoutes.register),
              onLogin: () => context.go(AppRoutes.authEntry),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.authEntry,
          builder: (context, state) {
            return AuthEntryScreen(
              onUserLogin: () => context.go(AppRoutes.login),
              onAdminLogin: () => context.go(AppRoutes.adminLogin),
              onRegister: () => context.go(AppRoutes.register),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) {
            return LoginScreen(
              authController: context.read<AuthController>(),
              onAuthenticated: (_) => context.go(AppRoutes.home),
              onNavigateToRegister: () => context.go(AppRoutes.register),
              onNavigateToAdminLogin: () => context.go(AppRoutes.adminLogin),
              onForgotPassword: () => context.go(AppRoutes.forgotPassword),
              onViewOnboarding: () => context.go(AppRoutes.onboarding),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.adminLogin,
          builder: (context, state) {
            return AdminLoginScreen(
              authController: context.read<AuthController>(),
              onAuthenticated: (_) => context.go(AppRoutes.adminDashboard),
              onNavigateToUserLogin: () => context.go(AppRoutes.login),
              onForgotPassword: () => context.go(AppRoutes.forgotPassword),
              onNavigateToAuthEntry: () => context.go(AppRoutes.authEntry),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.register,
          builder: (context, state) {
            final auth = context.read<AuthController>();
            return RegisterScreen(
              authController: auth,
              onAccountCreated: (_) => context.go(
                auth.isFirebaseConfigured && !auth.isEmailVerified
                    ? AppRoutes.verifyEmail
                    : AppRoutes.home,
              ),
              onNavigateToLogin: () => context.go(AppRoutes.login),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) {
            final initialEmail = state.uri.queryParameters['email'] ?? '';
            return ForgotPasswordScreen(
              authController: context.read<AuthController>(),
              initialEmail: initialEmail,
              onBackToLogin: () => context.go(AppRoutes.login),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.verifyEmail,
          builder: (context, state) {
            return VerifyEmailScreen(
              authController: context.read<AuthController>(),
              onContinue: () => context.go(
                roleController.isAdmin
                    ? AppRoutes.adminDashboard
                    : AppRoutes.home,
              ),
              onSignedOut: () => context.go(AppRoutes.authEntry),
            );
          },
        ),

        // --- Normal User navigation shell ---
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return AppShellPage(navigationShell: navigationShell);
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.home,
                  builder: (context, state) {
                    return HomeScreen(
                      controller: context.read<HomeController>(),
                      onExploreMentors: () => context.go(AppRoutes.mentors),
                      onOpenSessions: () => context.go(AppRoutes.sessions),
                      onOpenSettings: () => context.go(AppRoutes.settings),
                      onOpenTasks: () => context.go(AppRoutes.tasks),
                      onOpenMeetingHistory: () =>
                          context.go(AppRoutes.meetingHistory),
                    );
                  },
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'notifications',
                      builder: (context, state) {
                        return NotificationsScreen(
                          controller: context.read<NotificationsController>(),
                          onBack: () => context.go(AppRoutes.home),
                          onOpenRoute: context.go,
                        );
                      },
                    ),
                    GoRoute(
                      path: 'tasks',
                      builder: (context, state) {
                        final sessionId =
                            state.uri.queryParameters['sessionId'];
                        final homeController = context.read<HomeController>();
                        return TasksScreen(
                          tasksController: context.read<TasksController>(),
                          sessionsController:
                              context.read<SessionsController>(),
                          mentorsController: context.read<MentorsController>(),
                          initialSessionId: sessionId,
                          onBack: () => context.go(AppRoutes.home),
                          onTasksChanged: () =>
                              unawaited(homeController.loadDashboard()),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.mentors,
                  builder: (context, state) {
                    return MentorsScreen(
                      controller: context.read<MentorsController>(),
                      onOpenMentorDetail: (mentor) =>
                          context.go(AppRoutes.mentorDetail(mentor.id)),
                      onRequestSession: (mentor) =>
                          context.go(AppRoutes.bookMeetingFor(mentor.id)),
                    );
                  },
                  routes: <RouteBase>[
                    GoRoute(
                      path: ':id',
                      builder: (context, state) {
                        final mentorId = state.pathParameters['id'] ?? '';
                        return MentorDetailScreen(
                          mentorId: mentorId,
                          controller: context.read<MentorsController>(),
                          onBack: () => context.go(AppRoutes.mentors),
                          onRequestSession: (mentor) =>
                              context.go(AppRoutes.bookMeetingFor(mentor.id)),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.sessions,
                  builder: (context, state) {
                    final homeController = context.read<HomeController>();
                    return SessionsScreen(
                      controller: context.read<SessionsController>(),
                      agendaController: context.read<AgendaController>(),
                      onBookMeeting: () => context.go(AppRoutes.bookMeeting),
                      onOpenHistory: () => context.go(AppRoutes.meetingHistory),
                      onOpenMeetingDetail: (session) =>
                          context.go(AppRoutes.meetingDetail(session.id)),
                      onOpenAgenda: (session) =>
                          context.go(AppRoutes.meetingAgenda(session.id)),
                      onOpenTasks: (session) =>
                          context.go(AppRoutes.tasksForSession(session.id)),
                      onSessionCancelled: () {
                        unawaited(homeController.loadDashboard());
                        unawaited(
                          context
                              .read<NotificationsController>()
                              .emitEventNotification(
                                title: 'Meeting Cancelled',
                                body:
                                    'A scheduled meeting was cancelled and its time slot was released.',
                                type: AppNotificationType.meetingCancelled,
                                route: AppRoutes.meetingHistoryWithStatus(
                                  SessionStatus.cancelled.name,
                                ),
                              ),
                        );
                      },
                    );
                  },
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'history',
                      builder: (context, state) {
                        final rawStatus = state.uri.queryParameters['status'];
                        SessionStatus? initialStatus;
                        if (rawStatus != null && rawStatus.isNotEmpty) {
                          for (final value in SessionStatus.values) {
                            if (value.name.toLowerCase() ==
                                    rawStatus.toLowerCase() ||
                                value.label.toLowerCase() ==
                                    rawStatus.toLowerCase()) {
                              initialStatus = value;
                              break;
                            }
                          }
                        }
                        return MeetingHistoryScreen(
                          sessionsController:
                              context.read<SessionsController>(),
                          agendaController: context.read<AgendaController>(),
                          initialStatusFilter: initialStatus,
                          onBack: () => context.go(AppRoutes.sessions),
                          onBookMeeting: () =>
                              context.go(AppRoutes.bookMeeting),
                          onOpenMeetingDetail: (session) =>
                              context.go(AppRoutes.meetingDetail(session.id)),
                        );
                      },
                    ),
                    GoRoute(
                      path: 'book',
                      builder: (context, state) {
                        final auth = context.read<AuthController>();
                        final sessionsController =
                            context.read<SessionsController>();
                        final homeController = context.read<HomeController>();
                        final mentorId = state.uri.queryParameters['mentorId'];
                        final menteeId =
                            auth.currentUser?.uid ?? 'demo-user';
                        return BookMeetingScreen(
                          bookingController: context.read<BookingController>(),
                          mentorsController: context.read<MentorsController>(),
                          menteeId: menteeId,
                          initialMentorId: mentorId,
                          onBack: () => context.go(AppRoutes.sessions),
                          onBooked: (sessionId) {
                            unawaited(sessionsController.loadSessions());
                            unawaited(homeController.loadDashboard());
                            unawaited(
                              context
                                  .read<NotificationsController>()
                                  .emitEventNotification(
                                    title: 'Booking Request Submitted',
                                    body:
                                        'Your meeting request has been saved and is awaiting mentor approval.',
                                    type: AppNotificationType.bookingRequest,
                                    relatedSessionId: sessionId,
                                  ),
                            );
                            context.go(AppRoutes.sessions);
                          },
                        );
                      },
                    ),
                    GoRoute(
                      path: ':sessionId/agenda',
                      builder: (context, state) {
                        final sessionId =
                            state.pathParameters['sessionId'] ?? '';
                        return MeetingAgendaScreen(
                          sessionId: sessionId,
                          agendaController: context.read<AgendaController>(),
                          sessionsController:
                              context.read<SessionsController>(),
                          onBack: () => context.go(AppRoutes.sessions),
                          onEditAgenda: () => context
                              .go(AppRoutes.editMeetingAgenda(sessionId)),
                        );
                      },
                      routes: <RouteBase>[
                        GoRoute(
                          path: 'edit',
                          builder: (context, state) {
                            final sessionId =
                                state.pathParameters['sessionId'] ?? '';
                            final auth = context.read<AuthController>();
                            final ownerId =
                                auth.currentUser?.uid ?? 'demo-user';
                            return MeetingAgendaEditorScreen(
                              sessionId: sessionId,
                              ownerId: ownerId,
                              agendaController:
                                  context.read<AgendaController>(),
                              sessionsController:
                                  context.read<SessionsController>(),
                              onCancel: () => context
                                  .go(AppRoutes.meetingAgenda(sessionId)),
                              onSaved: (_) => context
                                  .go(AppRoutes.meetingAgenda(sessionId)),
                            );
                          },
                        ),
                      ],
                    ),
                    GoRoute(
                      path: ':sessionId',
                      builder: (context, state) {
                        final sessionId =
                            state.pathParameters['sessionId'] ?? '';
                        final homeController = context.read<HomeController>();
                        return MeetingDetailScreen(
                          sessionId: sessionId,
                          sessionsController:
                              context.read<SessionsController>(),
                          agendaController: context.read<AgendaController>(),
                          tasksController: context.read<TasksController>(),
                          mentorsController: context.read<MentorsController>(),
                          onBack: () => context.go(AppRoutes.meetingHistory),
                          onOpenAgenda: (session) =>
                              context.go(AppRoutes.meetingAgenda(session.id)),
                          onOpenTasks: (session) =>
                              context.go(AppRoutes.tasksForSession(session.id)),
                          onBookAgain: (mentorId) =>
                              context.go(AppRoutes.bookMeetingFor(mentorId)),
                          onSessionCancelled: () {
                            unawaited(homeController.loadDashboard());
                            unawaited(
                              context
                                  .read<NotificationsController>()
                                  .emitEventNotification(
                                    title: 'Meeting Cancelled',
                                    body:
                                        'The meeting was cancelled and the reserved time slot was released.',
                                    type: AppNotificationType.meetingCancelled,
                                    relatedSessionId: sessionId,
                                  ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (context, state) {
                    return ProfileScreen(
                      profileController: context.read<ProfileController>(),
                      onEditProfile: () => context.go(AppRoutes.editProfile),
                      onOpenSettings: () => context.go(AppRoutes.settings),
                    );
                  },
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'edit',
                      builder: (context, state) {
                        return EditProfileScreen(
                          profileController: context.read<ProfileController>(),
                          onSaved: () => context.go(AppRoutes.profile),
                          onCancel: () => context.go(AppRoutes.profile),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.settings,
                  builder: (context, state) {
                    return SettingsScreen(
                      themeController: context.read<ThemeController>(),
                    );
                  },
                ),
              ],
            ),
          ],
        ),

        // --- Separate Admin Portal navigation shell ---
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return AdminShellPage(navigationShell: navigationShell);
          },
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.adminDashboard,
                  builder: (context, state) {
                    return AdminDashboardScreen(
                      adminController: context.read<AdminController>(),
                      mentorsController: context.read<MentorsController>(),
                      sessionsController: context.read<SessionsController>(),
                      onManageUsers: () => context.go(AppRoutes.adminUsers),
                      onManageMentors: () =>
                          context.go(AppRoutes.adminMentors),
                      onManageSessions: () =>
                          context.go(AppRoutes.adminSessions),
                      onOpenReports: () => context.go(AppRoutes.adminReports),
                    );
                  },
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'reports',
                      builder: (context, state) {
                        return AdminReportsScreen(
                          adminController: context.read<AdminController>(),
                          mentorsController: context.read<MentorsController>(),
                          sessionsController:
                              context.read<SessionsController>(),
                          tasksController: context.read<TasksController>(),
                          onBack: () => context.go(AppRoutes.adminDashboard),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.adminUsers,
                  builder: (context, state) => AdminUsersScreen(
                    adminController: context.read<AdminController>(),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.adminMentors,
                  builder: (context, state) {
                    return AdminMentorsScreen(
                      controller: context.read<MentorsController>(),
                      adminController: context.read<AdminController>(),
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.adminSessions,
                  builder: (context, state) {
                    return AdminSessionsScreen(
                      controller: context.read<SessionsController>(),
                      adminController: context.read<AdminController>(),
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.adminSettings,
                  builder: (context, state) {
                    return SettingsScreen(
                      themeController: context.read<ThemeController>(),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => _NotFoundScreen(
        uri: state.uri.toString(),
        fallbackRoute: roleController.isAdmin
            ? AppRoutes.adminDashboard
            : AppRoutes.home,
      ),
    );
  }
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen({
    required this.uri,
    required this.fallbackRoute,
  });

  final String uri;
  final String fallbackRoute;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: EmptyStateView(
        icon: Icons.explore_off_outlined,
        title: '404 — Route not found',
        message: 'No Mentorio screen matches "$uri".',
        actionLabel: 'Go home',
        onAction: () => context.go(fallbackRoute),
      ),
    );
  }
}
