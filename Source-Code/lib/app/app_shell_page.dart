import 'package:flutter/material.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/home/presentation/screens/home_screen.dart';
import 'package:mentorio/features/mentors/presentation/screens/mentors_screen.dart';
import 'package:mentorio/features/profile/presentation/screens/profile_screen.dart';
import 'package:mentorio/features/sessions/presentation/screens/sessions_screen.dart';
import 'package:mentorio/features/settings/presentation/screens/settings_screen.dart';
import 'package:mentorio/shared/widgets/app_scaffold_shell.dart';

/// Top-level adaptive shell hosting Mentorio's primary navigation tabs.
class AppShellPage extends StatefulWidget {
  const AppShellPage({
    this.initialIndex = 0,
    super.key,
  });

  final int initialIndex;

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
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

  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex =
        widget.initialIndex.clamp(0, _destinations.length - 1).toInt();
  }

  void _selectTab(int index) {
    if (_selectedIndex == index) {
      return;
    }
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = AppDependenciesScope.of(context);

    final pages = <Widget>[
      HomeScreen(
        controller: dependencies.homeController,
        onExploreMentors: () => _selectTab(1),
        onOpenSessions: () => _selectTab(2),
        onOpenSettings: () => _selectTab(4),
      ),
      MentorsScreen(
        controller: dependencies.mentorsController,
      ),
      SessionsScreen(
        controller: dependencies.sessionsController,
      ),
      ProfileScreen(
        onOpenSettings: () => _selectTab(4),
      ),
      SettingsScreen(
        themeController: dependencies.themeController,
      ),
    ];

    return AppScaffoldShell(
      destinations: _destinations,
      selectedIndex: _selectedIndex,
      onDestinationSelected: _selectTab,
      actions: <Widget>[
        IconButton(
          tooltip: 'Toggle theme',
          icon: const Icon(Icons.brightness_6_outlined),
          onPressed: () {
            final current = dependencies.themeController.themeMode;
            final next = current == ThemeMode.dark
                ? ThemeMode.light
                : ThemeMode.dark;
            dependencies.themeController.setThemeMode(next);
          },
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
    );
  }
}
