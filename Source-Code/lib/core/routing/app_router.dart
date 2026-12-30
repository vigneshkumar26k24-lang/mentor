import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/app/app_shell_page.dart';
import 'package:mentorio/core/routing/app_routes.dart';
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

/// Declarative router powered by `go_router` supporting Android navigation
/// and Web browser URL synchronization with preserved tab state.
abstract final class AppRouter {
  static GoRouter createRouter({
    String initialLocation = AppRoutes.home,
  }) {
    return GoRouter(
      initialLocation: initialLocation,
      routes: <RouteBase>[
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
                    final homeController = context.read<HomeController>();
                    return HomeScreen(
                      controller: homeController,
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
      ],
      errorBuilder: (context, state) => _NotFoundScreen(
        uri: state.uri.toString(),
      ),
    );
  }
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen({required this.uri});

  final String uri;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: EmptyStateView(
        icon: Icons.explore_off_outlined,
        title: '404 — Route not found',
        message: 'No Mentorio screen matches "$uri".',
        actionLabel: 'Go home',
        onAction: () => context.go(AppRoutes.home),
      ),
    );
  }
}
