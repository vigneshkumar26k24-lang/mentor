import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_scaffold_shell.dart';
import 'package:provider/provider.dart';

/// Navigation shell for **normal users** (mobile bottom bar + Web sidebar).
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _RoleShellHost(
      navigationShell: navigationShell,
      destinations: _destinations,
      roleLabel: UserRole.user.label,
      accentColor: isDark ? AppColors.primaryLight : AppColors.primary,
      switchLabel: 'Admin Portal',
      switchIcon: Icons.admin_panel_settings_outlined,
      switchTooltip: 'Switch to Admin Portal',
      onSwitchRole: () async {
        await context.read<UserRoleController>().setRole(UserRole.admin);
        if (context.mounted) {
          context.go(AppRoutes.adminDashboard);
        }
      },
    );
  }
}

/// Navigation shell for **administrators** (separate mobile bottom bar + Web sidebar).
class AdminShellPage extends StatelessWidget {
  const AdminShellPage({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  static const List<AppNavDestination> _destinations = <AppNavDestination>[
    AppNavDestination(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      route: AppRoutes.adminDashboard,
    ),
    AppNavDestination(
      label: 'Users',
      icon: Icons.manage_accounts_outlined,
      selectedIcon: Icons.manage_accounts_rounded,
      route: AppRoutes.adminUsers,
    ),
    AppNavDestination(
      label: 'Mentors',
      icon: Icons.verified_user_outlined,
      selectedIcon: Icons.verified_user_rounded,
      route: AppRoutes.adminMentors,
    ),
    AppNavDestination(
      label: 'Sessions',
      icon: Icons.event_note_outlined,
      selectedIcon: Icons.event_note_rounded,
      route: AppRoutes.adminSessions,
    ),
    AppNavDestination(
      label: 'Settings',
      icon: Icons.tune_outlined,
      selectedIcon: Icons.tune_rounded,
      route: AppRoutes.adminSettings,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return _RoleShellHost(
      navigationShell: navigationShell,
      destinations: _destinations,
      roleLabel: UserRole.admin.label,
      accentColor: isDark ? AppColors.secondaryLight : AppColors.secondary,
      switchLabel: 'User View',
      switchIcon: Icons.person_outline_rounded,
      switchTooltip: 'Switch to User Workspace',
      onSwitchRole: () async {
        await context.read<UserRoleController>().setRole(UserRole.user);
        if (context.mounted) {
          context.go(AppRoutes.home);
        }
      },
    );
  }
}

class _RoleShellHost extends StatelessWidget {
  const _RoleShellHost({
    required this.navigationShell,
    required this.destinations,
    required this.roleLabel,
    required this.accentColor,
    required this.switchLabel,
    required this.switchIcon,
    required this.switchTooltip,
    required this.onSwitchRole,
  });

  final StatefulNavigationShell navigationShell;
  final List<AppNavDestination> destinations;
  final String roleLabel;
  final Color accentColor;
  final String switchLabel;
  final IconData switchIcon;
  final String switchTooltip;
  final VoidCallback onSwitchRole;

  void _onSelectTab(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeController = context.read<ThemeController>();
    final screenType = Responsive.of(context);
    final isDesktop = screenType == DeviceScreenType.desktop;

    final footer = isDesktop
        ? AppButton(
            label: switchLabel,
            icon: switchIcon,
            variant: AppButtonVariant.outlined,
            isExpanded: true,
            onPressed: onSwitchRole,
          )
        : IconButton(
            tooltip: switchTooltip,
            icon: Icon(switchIcon),
            onPressed: onSwitchRole,
          );

    return AppScaffoldShell(
      destinations: destinations,
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: _onSelectTab,
      roleLabel: roleLabel,
      accentColor: accentColor,
      sidebarFooter: footer,
      actions: <Widget>[
        IconButton(
          tooltip: switchTooltip,
          icon: Icon(switchIcon),
          onPressed: onSwitchRole,
        ),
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
        const SizedBox(width: AppSpacing.xs),
      ],
      body: navigationShell,
    );
  }
}
