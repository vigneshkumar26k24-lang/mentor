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

/// Mentorio overview dashboard adapting smoothly from Android phones to Web.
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
    final isMobile = Responsive.isMobile(context);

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
                      columns: isMobile ? 1 : 3,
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
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),
                    const AppSectionHeader(
                      title: 'Quick Actions',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    QuickActionCard(
                      title: 'Browse Mentors',
                      subtitle: 'Explore mentors by skill, role, or company',
                      icon: Icons.groups_rounded,
                      onTap: widget.onExploreMentors,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    QuickActionCard(
                      title: 'Manage Sessions',
                      subtitle: 'Review your schedule and session history',
                      icon: Icons.calendar_month_rounded,
                      onTap: widget.onOpenSessions,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    QuickActionCard(
                      title: 'App Preferences',
                      subtitle: 'Switch light/dark theme and platform options',
                      icon: Icons.tune_rounded,
                      onTap: widget.onOpenSettings,
                    ),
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
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[
            theme.colorScheme.primary,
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
              '${AppConstants.appTagline}. Your Phase 1 foundation is ready for Android and Web.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: Colors.white.withAlpha(230),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primaryDark,
              ),
              onPressed: onExploreMentors,
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Find a mentor'),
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
    final cards = <Widget>[
      StatMetricCard(
        label: 'Available Mentors',
        value: data.activeMentorCount.toString(),
        icon: Icons.people_outline_rounded,
        accentColor: AppColors.primary,
      ),
      StatMetricCard(
        label: 'Upcoming Sessions',
        value: data.upcomingSessionCount.toString(),
        icon: Icons.schedule_rounded,
        accentColor: AppColors.secondary,
      ),
      StatMetricCard(
        label: 'Completed Sessions',
        value: data.completedSessionCount.toString(),
        icon: Icons.task_alt_rounded,
        accentColor: AppColors.success,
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

    return Row(
      children: <Widget>[
        for (var i = 0; i < cards.length; i++) ...<Widget>[
          Expanded(child: cards[i]),
          if (i < cards.length - 1) const SizedBox(width: AppSpacing.md),
        ],
      ],
    );
  }
}
