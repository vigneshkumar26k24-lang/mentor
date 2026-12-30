import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/home/presentation/widgets/progress_chart_card.dart';
import 'package:mentorio/features/home/presentation/widgets/quick_action_card.dart';
import 'package:mentorio/features/home/presentation/widgets/stat_metric_card.dart';
import 'package:mentorio/features/sessions/presentation/widgets/session_card.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Mentorio overview dashboard designed for clarity, comfort, and
/// responsiveness across Android phones, tablets, and Web desktop.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.controller,
    required this.onExploreMentors,
    required this.onOpenSessions,
    required this.onOpenSettings,
    super.key,
  });

  final HomeController controller;
  final VoidCallback onExploreMentors;
  final VoidCallback onOpenSessions;
  final VoidCallback onOpenSettings;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.data == null && !widget.controller.isLoading) {
      widget.controller.loadDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenType = Responsive.of(context);
    final metricColumns = switch (screenType) {
      DeviceScreenType.desktop => 3,
      DeviceScreenType.tablet => 2,
      DeviceScreenType.mobile => 1,
    };

    return ResponsiveContentContainer(
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          return AsyncStateView<HomeDashboardData>(
            isLoading: widget.controller.isLoading,
            data: widget.controller.data,
            errorMessage: widget.controller.errorMessage,
            onRetry: widget.controller.loadDashboard,
            builder: (context, data) {
              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _WelcomeBanner(
                      onExploreMentors: widget.onExploreMentors,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const AppSectionHeader(
                      title: 'Overview',
                      subtitle: 'Your mentorship snapshot for this week.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _MetricsGrid(
                      data: data,
                      columns: metricColumns,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const ProgressChartCard(),
                    const SizedBox(height: AppSpacing.xl),
                    AppSectionHeader(
                      title: 'Next Up',
                      actionLabel: 'View all',
                      onActionPressed: widget.onOpenSessions,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (data.nextSession != null)
                      SessionCard(
                        session: data.nextSession!,
                        onTap: widget.onOpenSessions,
                      )
                    else
                      AppCard(
                        child: Text(
                          'No upcoming sessions scheduled yet.',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    const AppSectionHeader(
                      title: 'Quick Actions',
                      subtitle: 'Choose a task below to get started.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _QuickActionsGrid(
                      isDesktop: screenType == DeviceScreenType.desktop,
                      onExploreMentors: widget.onExploreMentors,
                      onOpenSessions: widget.onOpenSessions,
                      onOpenSettings: widget.onOpenSettings,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _WelcomeBanner extends StatelessWidget {
  const _WelcomeBanner({required this.onExploreMentors});

  final VoidCallback onExploreMentors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            AppColors.primary,
            AppColors.secondary,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: AppRadius.xlBorder,
      ),
      child: Padding(
        padding: EdgeInsets.all(isMobile ? AppSpacing.xl : AppSpacing.xxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Welcome to ${AppConstants.appName}',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              '${AppConstants.appTagline}. Simple navigation, large buttons, and clear typography for every screen.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.white.withAlpha(242),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              width: isMobile ? double.infinity : null,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primaryDark,
                  minimumSize: const Size(
                    AppTouchTargets.minInteractive,
                    AppTouchTargets.largeButtonHeight,
                  ),
                ),
                onPressed: onExploreMentors,
                icon: const Icon(Icons.arrow_forward_rounded, size: 24),
                label: const Text('Find a mentor'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.data,
    required this.columns,
  });

  final HomeDashboardData data;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cards = <Widget>[
      StatMetricCard(
        label: 'Available Mentors',
        value: data.activeMentorCount.toString(),
        icon: Icons.people_outline_rounded,
        accentColor: isDark ? AppColors.primaryLight : AppColors.primary,
      ),
      StatMetricCard(
        label: 'Upcoming Sessions',
        value: data.upcomingSessionCount.toString(),
        icon: Icons.schedule_rounded,
        accentColor: isDark ? AppColors.secondaryLight : AppColors.secondary,
      ),
      StatMetricCard(
        label: 'Completed Sessions',
        value: data.completedSessionCount.toString(),
        icon: Icons.task_alt_rounded,
        accentColor: isDark ? AppColors.successDark : AppColors.success,
      ),
    ];

    if (columns == 1) {
      return Column(
        children: <Widget>[
          for (var i = 0; i < cards.length; i++) ...<Widget>[
            cards[i],
            if (i < cards.length - 1) const SizedBox(height: AppSpacing.md),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = AppSpacing.md;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: cards
              .map((card) => SizedBox(width: cardWidth, child: card))
              .toList(),
        );
      },
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  const _QuickActionsGrid({
    required this.isDesktop,
    required this.onExploreMentors,
    required this.onOpenSessions,
    required this.onOpenSettings,
  });

  final bool isDesktop;
  final VoidCallback onExploreMentors;
  final VoidCallback onOpenSessions;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final actions = <Widget>[
      QuickActionCard(
        title: 'Browse Mentors',
        subtitle: 'Find mentors by skill, role, or company',
        icon: Icons.groups_rounded,
        onTap: onExploreMentors,
      ),
      QuickActionCard(
        title: 'Manage Sessions',
        subtitle: 'Review your schedule and session notes',
        icon: Icons.calendar_month_rounded,
        onTap: onOpenSessions,
      ),
      QuickActionCard(
        title: 'Display & Text Size',
        subtitle: 'Switch theme colors and enlarge fonts',
        icon: Icons.text_fields_rounded,
        onTap: onOpenSettings,
      ),
    ];

    if (!isDesktop) {
      return Column(
        children: <Widget>[
          for (var i = 0; i < actions.length; i++) ...<Widget>[
            actions[i],
            if (i < actions.length - 1) const SizedBox(height: AppSpacing.md),
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        for (var i = 0; i < actions.length; i++) ...<Widget>[
          Expanded(child: actions[i]),
          if (i < actions.length - 1) const SizedBox(width: AppSpacing.md),
        ],
      ],
    );
  }
}
