import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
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
      actionLabel: 'Sign Out',
      actionIcon: Icons.logout_rounded,
      actionTooltip: 'Sign out',
      onAction: () => unawaited(_signOut(context)),
      onOpenNotifications: () => context.go(AppRoutes.notifications),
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
      actionLabel: 'Sign Out',
      actionIcon: Icons.logout_rounded,
      actionTooltip: 'Sign out',
      onAction: () => unawaited(_signOut(context)),
    );
  }
}

Future<void> _signOut(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final result = await context.read<AuthController>().signOut();
  if (!context.mounted) {
    return;
  }
  switch (result) {
    case Success<void>():
      messenger.showSnackBar(
        const SnackBar(content: Text('You have been signed out successfully.')),
      );
      context.go(AppRoutes.authEntry);
    case ErrorResult<void>(:final failure):
      messenger.showSnackBar(
        SnackBar(content: Text(failure.message)),
      );
  }
}

class _RoleShellHost extends StatelessWidget {
  const _RoleShellHost({
    required this.navigationShell,
    required this.destinations,
    required this.roleLabel,
    required this.accentColor,
    required this.actionLabel,
    required this.actionIcon,
    required this.actionTooltip,
    required this.onAction,
    this.onOpenNotifications,
  });

  final StatefulNavigationShell navigationShell;
  final List<AppNavDestination> destinations;
  final String roleLabel;
  final Color accentColor;
  final String actionLabel;
  final IconData actionIcon;
  final String actionTooltip;
  final VoidCallback onAction;
  final VoidCallback? onOpenNotifications;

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
            label: actionLabel,
            icon: actionIcon,
            variant: AppButtonVariant.outlined,
            isExpanded: true,
            onPressed: onAction,
          )
        : IconButton(
            tooltip: actionTooltip,
            icon: Icon(actionIcon),
            onPressed: onAction,
          );

    final authController = context.watch<AuthController>();
    final notificationsController = context.watch<NotificationsController>();
    final unreadNotifications = notificationsController.unreadCount;
    final showVerifyBanner =
        authController.isFirebaseConfigured && !authController.isEmailVerified;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final warningColor = isDark ? AppColors.warningDark : AppColors.warning;

    final bodyContent = showVerifyBanner
        ? Column(
            children: <Widget>[
              Material(
                color: warningColor.withAlpha(isDark ? 42 : 24),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.mark_email_unread_outlined,
                        color: warningColor,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Please verify your email address to secure your account.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.verifyEmail),
                        child: const Text('Verify'),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(child: navigationShell),
            ],
          )
        : navigationShell;

    return AppScaffoldShell(
      destinations: destinations,
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: _onSelectTab,
      roleLabel: roleLabel,
      accentColor: accentColor,
      sidebarFooter: footer,
      actions: <Widget>[
        if (onOpenNotifications != null)
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: unreadNotifications > 0,
              label: Text(
                unreadNotifications > 99 ? '99+' : '$unreadNotifications',
              ),
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: onOpenNotifications,
          ),
        IconButton(
          tooltip: actionTooltip,
          icon: Icon(actionIcon),
          onPressed: onAction,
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
      body: bodyContent,
    );
  }
}
