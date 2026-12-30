import 'package:flutter/material.dart';
import 'package:mentorio/app/app_shell_page.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';

/// Central route generator supporting Web URL paths and named navigation.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final routeName = settings.name ?? AppRoutes.home;

    return switch (routeName) {
      AppRoutes.home => _buildPageRoute(
          settings,
          const AppShellPage(initialIndex: 0),
        ),
      AppRoutes.mentors => _buildPageRoute(
          settings,
          const AppShellPage(initialIndex: 1),
        ),
      AppRoutes.sessions => _buildPageRoute(
          settings,
          const AppShellPage(initialIndex: 2),
        ),
      AppRoutes.profile => _buildPageRoute(
          settings,
          const AppShellPage(initialIndex: 3),
        ),
      AppRoutes.settings => _buildPageRoute(
          settings,
          const AppShellPage(initialIndex: 4),
        ),
      _ => _buildPageRoute(
          settings,
          const _NotFoundScreen(),
        ),
    };
  }

  static MaterialPageRoute<void> _buildPageRoute(
    RouteSettings settings,
    Widget page,
  ) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => page,
    );
  }
}

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: EmptyStateView(
        icon: Icons.explore_off_outlined,
        title: '404 — Route not found',
        message: 'The page you requested does not exist in Mentorio.',
        actionLabel: 'Go home',
        onAction: () => Navigator.of(context)
            .pushNamedAndRemoveUntil(AppRoutes.home, (_) => false),
      ),
    );
  }
}
