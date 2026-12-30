import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/app/app_shell_page.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_mentors_screen.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_sessions_screen.dart';
import 'package:mentorio/features/admin/presentation/screens/admin_users_screen.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/home/presentation/screens/home_screen.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/mentors/presentation/screens/mentors_screen.dart';
import 'package:mentorio/features/profile/presentation/screens/profile_screen.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/screens/sessions_screen.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';
import 'package:mentorio/features/settings/presentation/screens/settings_screen.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:provider/provider.dart';

/// Role-aware declarative router powered by `go_router`.
///
/// Hosts **separate** `StatefulShellRoute.indexedStack` trees for:
/// - **Normal User**: `/`, `/mentors`, `/sessions`, `/profile`, `/settings`
/// - **Admin Portal**: `/admin`, `/admin/users`, `/admin/mentors`,
///   `/admin/sessions`, `/admin/settings`
abstract final class AppRouter {
  static GoRouter createRouter({
    required UserRoleController roleController,
    String? initialLocation,
  }) {
    final startLocation = initialLocation ??
        (roleController.isAdmin ? AppRoutes.adminDashboard : AppRoutes.home);

    return GoRouter(
      initialLocation: startLocation,
      refreshListenable: roleController,
      redirect: (context, state) {
        final location = state.matchedLocation;
        final isAdminLocation = AppRoutes.isAdminRoute(location);

        if (roleController.isAdmin && !isAdminLocation) {
          return AppRoutes.adminDashboard;
        }
        if (!roleController.isAdmin && isAdminLocation) {
          return AppRoutes.home;
        }
        return null;
      },
      routes: <RouteBase>[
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
                    );
                  },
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
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.sessions,
                  builder: (context, state) {
                    return SessionsScreen(
                      controller: context.read<SessionsController>(),
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (context, state) {
                    return ProfileScreen(
                      onOpenSettings: () => context.go(AppRoutes.settings),
                    );
                  },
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
                      onManageUsers: () => context.go(AppRoutes.adminUsers),
                      onManageMentors: () =>
                          context.go(AppRoutes.adminMentors),
                      onManageSessions: () =>
                          context.go(AppRoutes.adminSessions),
                    );
                  },
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.adminUsers,
                  builder: (context, state) => const AdminUsersScreen(),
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
