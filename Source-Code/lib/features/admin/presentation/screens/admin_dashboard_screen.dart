import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/home/presentation/widgets/progress_chart_card.dart';
import 'package:mentorio/features/home/presentation/widgets/quick_action_card.dart';
import 'package:mentorio/features/home/presentation/widgets/stat_metric_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin overview dashboard with platform KPIs, chart, and management links.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({
    required this.onManageUsers,
    required this.onManageMentors,
    required this.onManageSessions,
    super.key,
  });

  final VoidCallback onManageUsers;
  final VoidCallback onManageMentors;
  final VoidCallback onManageSessions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenType = Responsive.of(context);
    final columns = switch (screenType) {
      DeviceScreenType.desktop => 4,
      DeviceScreenType.tablet => 2,
      DeviceScreenType.mobile => 1,
    };

    final metrics = <Widget>[
      StatMetricCard(
        label: 'Total Users',
        value: '248',
        icon: Icons.people_rounded,
        accentColor: isDark ? AppColors.primaryLight : AppColors.primary,
      ),
      StatMetricCard(
        label: 'Active Mentors',
        value: '36',
        icon: Icons.workspace_premium_rounded,
        accentColor: isDark ? AppColors.secondaryLight : AppColors.secondary,
      ),
      StatMetricCard(
        label: 'Pending Approvals',
        value: '4',
        icon: Icons.pending_actions_rounded,
        accentColor: isDark ? AppColors.warningDark : AppColors.warning,
      ),
      StatMetricCard(
        label: 'Weekly Sessions',
        value: '62',
        icon: Icons.event_available_rounded,
        accentColor: isDark ? AppColors.successDark : AppColors.success,
      ),
    ];

    return ResponsiveContentContainer(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: <Color>[
                    AppColors.secondary,
                    AppColors.primary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: AppRadius.xlBorder,
              ),
              child: Padding(
                padding: EdgeInsets.all(
                  screenType == DeviceScreenType.mobile
                      ? AppSpacing.xl
                      : AppSpacing.xxl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Admin Portal',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Manage users, approve mentors, and monitor mentorship sessions across Android and Web.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withAlpha(242),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Platform Metrics',
              subtitle: 'Snapshot of active Mentorio operations.',
            ),
            const SizedBox(height: AppSpacing.md),
            if (columns == 1)
              Column(
                children: <Widget>[
                  for (var i = 0; i < metrics.length; i++) ...<Widget>[
                    metrics[i],
                    if (i < metrics.length - 1)
                      const SizedBox(height: AppSpacing.md),
                  ],
                ],
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  const spacing = AppSpacing.md;
                  final cardWidth =
                      (constraints.maxWidth - spacing * (columns - 1)) /
                          columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: metrics
                        .map((card) => SizedBox(width: cardWidth, child: card))
                        .toList(),
                  );
                },
              ),
            const SizedBox(height: AppSpacing.lg),
            const ProgressChartCard(
              weeklyHours: <double>[8, 12, 10, 14, 15, 11, 9],
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Admin Shortcuts',
              subtitle: 'Jump directly to common management tasks.',
            ),
            const SizedBox(height: AppSpacing.md),
            QuickActionCard(
              title: 'Manage Users',
              subtitle: 'Search accounts, review roles, and update access',
              icon: Icons.manage_accounts_rounded,
              onTap: onManageUsers,
            ),
            const SizedBox(height: AppSpacing.md),
            QuickActionCard(
              title: 'Review Mentors',
              subtitle: 'Approve new mentor applications and availability',
              icon: Icons.verified_user_rounded,
              onTap: onManageMentors,
            ),
            const SizedBox(height: AppSpacing.md),
            QuickActionCard(
              title: 'Monitor Sessions',
              subtitle: 'Track upcoming and completed mentorship sessions',
              icon: Icons.calendar_view_week_rounded,
              onTap: onManageSessions,
            ),
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }
}
