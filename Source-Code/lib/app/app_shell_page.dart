import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';
import 'package:mentorio/shared/widgets/app_scaffold_shell.dart';
import 'package:provider/provider.dart';

/// Top-level adaptive shell backed by `go_router`'s [StatefulNavigationShell].
class AppShellPage extends StatelessWidget {
  const AppShellPage({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  static const List<AppNavDestination> _destinations = <AppNavDestination>[
    AppNavDestination(
      label: 'Home',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
      route: AppRoutes.home,
    ),
    AppNavDestination(
      label: 'Mentors',
      icon: Icons.groups_outlined,
      selectedIcon: Icons.groups_rounded,
      route: AppRoutes.mentors,
    ),
    AppNavDestination(
      label: 'Sessions',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
      route: AppRoutes.sessions,
    ),
    AppNavDestination(
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      selectedIcon: Icons.person_rounded,
      route: AppRoutes.profile,
    ),
    AppNavDestination(
      label: 'Settings',
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings_rounded,
      route: AppRoutes.settings,
    ),
  ];

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeController = context.read<ThemeController>();

    return AppScaffoldShell(
      destinations: _destinations,
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: _onSelectTab,
      actions: <Widget>[
        IconButton(
          tooltip: 'Toggle theme',
          icon: const Icon(Icons.brightness_6_outlined),
          onPressed: () {
            final next = themeController.themeMode == ThemeMode.dark
                ? ThemeMode.light
                : ThemeMode.dark;
            themeController.setThemeMode(next);
          },
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
      body: navigationShell,
    );
  }
}
