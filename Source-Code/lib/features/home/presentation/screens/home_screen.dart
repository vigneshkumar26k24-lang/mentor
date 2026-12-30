import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/home/presentation/widgets/dashboard_feed_widgets.dart';
import 'package:mentorio/features/home/presentation/widgets/progress_chart_card.dart';
import 'package:mentorio/features/home/presentation/widgets/quick_action_card.dart';
import 'package:mentorio/features/home/presentation/widgets/stat_metric_card.dart';
import 'package:mentorio/features/profile/presentation/controllers/profile_controller.dart';
import 'package:mentorio/features/sessions/presentation/widgets/session_card.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';
import 'package:provider/provider.dart';

/// Personalized Mentorio user dashboard displaying upcoming mentor meetings,
/// completed meetings, pending tasks, and recent activities from live
/// Firebase Cloud Firestore streams (with local fallback in demo mode).
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.controller,
    required this.onExploreMentors,
    required this.onOpenSessions,
    required this.onOpenSettings,
    this.onOpenTasks,
    this.onOpenMeetingHistory,
    super.key,
  });

  final HomeController controller;
  final VoidCallback onExploreMentors;
  final VoidCallback onOpenSessions;
  final VoidCallback onOpenSettings;
  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenMeetingHistory;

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

  String _greetingForNow() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    }
    if (hour < 17) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  String _firstName(BuildContext context) {
    final profileController = context.watch<ProfileController>();
    final fullName = profileController.profile.name.trim();
    if (fullName.isEmpty) {
      return '';
    }
    return fullName.split(RegExp(r'\s+')).first;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenType = Responsive.of(context);
    final metricColumns = switch (screenType) {
      DeviceScreenType.desktop => 4,
      DeviceScreenType.tablet => 2,
      DeviceScreenType.mobile => 1,
    };
    final firstName = _firstName(context);
    final greeting = firstName.isNotEmpty
        ? '${_greetingForNow()}, $firstName'
        : 'Welcome to ${AppConstants.appName}';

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
              final pendingTasks = data.pendingTasks;

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _WelcomeBanner(
                      greeting: greeting,
                      isLiveFirebase: data.isLiveFirebase,
                      upcomingCount: data.upcomingSessionCount,
                      pendingTaskCount: data.pendingTaskCount,
                      onExploreMentors: widget.onExploreMentors,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    const AppSectionHeader(
                      title: 'Overview',
                      subtitle: 'Your live mentorship summary.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _MetricsGrid(
                      data: data,
                      columns: metricColumns,
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Upcoming Mentor Meetings ---
                    AppSectionHeader(
                      title: 'Upcoming Mentor Meetings',
                      subtitle: data.upcomingSessionCount == 0
                          ? 'No meetings scheduled yet.'
                          : '${data.upcomingSessionCount} scheduled meeting(s).',
                      actionLabel: 'View all',
                      onActionPressed: widget.onOpenSessions,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (data.upcomingSessions.isNotEmpty)
                      Column(
                        children: <Widget>[
                          for (var i = 0;
                              i < data.upcomingSessions.take(2).length;
                              i++) ...<Widget>[
                            SessionCard(
                              session: data.upcomingSessions[i],
                              onTap: widget.onOpenSessions,
                            ),
                            if (i < data.upcomingSessions.take(2).length - 1)
                              const SizedBox(height: AppSpacing.md),
                          ],
                        ],
                      )
                    else
                      AppCard(
                        child: Text(
                          'No upcoming mentor meetings yet. Browse mentors to schedule one.',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Pending Tasks ---
                    AppSectionHeader(
                      title: 'Pending Tasks',
                      subtitle: pendingTasks.isEmpty
                          ? 'All caught up! Great job.'
                          : '${pendingTasks.length} action item(s) waiting for you.',
                      actionLabel:
                          widget.onOpenTasks != null ? 'Manage' : null,
                      onActionPressed: widget.onOpenTasks,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (data.tasks.isEmpty)
                      AppCard(
                        child: Text(
                          'No tasks assigned yet.',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    else
                      Column(
                        children: <Widget>[
                          for (var i = 0; i < data.tasks.length; i++) ...<Widget>[
                            TaskItemCard(
                              task: data.tasks[i],
                              onToggle: () => widget.controller
                                  .toggleTask(data.tasks[i].id),
                            ),
                            if (i < data.tasks.length - 1)
                              const SizedBox(height: AppSpacing.sm),
                          ],
                        ],
                      ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Completed Meetings ---
                    AppSectionHeader(
                      title: 'Completed Meetings',
                      subtitle: data.completedSessionCount == 0
                          ? 'Completed meetings will appear here.'
                          : '${data.completedSessionCount} meeting(s) completed.',
                      actionLabel: 'History',
                      onActionPressed:
                          widget.onOpenMeetingHistory ?? widget.onOpenSessions,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (data.completedSessions.isNotEmpty)
                      Column(
                        children: <Widget>[
                          for (var i = 0;
                              i < data.completedSessions.take(2).length;
                              i++) ...<Widget>[
                            SessionCard(
                              session: data.completedSessions[i],
                              onTap: widget.onOpenSessions,
                            ),
                            if (i < data.completedSessions.take(2).length - 1)
                              const SizedBox(height: AppSpacing.md),
                          ],
                        ],
                      )
                    else
                      AppCard(
                        child: Text(
                          'No completed meetings recorded yet.',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Progress Chart ---
                    const ProgressChartCard(),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Recent Activities ---
                    const AppSectionHeader(
                      title: 'Recent Activities',
                      subtitle: 'Latest updates from your mentorship journey.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: data.recentActivities.isEmpty
                          ? Text(
                              'No recent activity yet.',
                              style: theme.textTheme.bodyLarge,
                            )
                          : Column(
                              children: <Widget>[
                                for (var i = 0;
                                    i < data.recentActivities.take(5).length;
                                    i++) ...<Widget>[
                                  ActivityFeedItem(
                                    activity: data.recentActivities[i],
                                  ),
                                  if (i <
                                      data.recentActivities.take(5).length - 1)
                                    const Divider(),
                                ],
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xl),

                    // --- Quick Actions ---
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
  const _WelcomeBanner({
    required this.greeting,
    required this.isLiveFirebase,
    required this.upcomingCount,
    required this.pendingTaskCount,
    required this.onExploreMentors,
  });

  final String greeting;
  final bool isLiveFirebase;
  final int upcomingCount;
  final int pendingTaskCount;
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
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(42),
                    borderRadius: AppRadius.fullBorder,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          isLiveFirebase
                              ? Icons.cloud_done_rounded
                              : Icons.cloud_off_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          isLiveFirebase ? 'Live Firebase' : 'Demo Data',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              greeting,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'You have $upcomingCount upcoming meeting(s) and $pendingTaskCount pending task(s).',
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
        label: 'Upcoming Meetings',
        value: data.upcomingSessionCount.toString(),
        icon: Icons.schedule_rounded,
        accentColor: isDark ? AppColors.secondaryLight : AppColors.secondary,
      ),
      StatMetricCard(
        label: 'Completed Meetings',
        value: data.completedSessionCount.toString(),
        icon: Icons.task_alt_rounded,
        accentColor: isDark ? AppColors.successDark : AppColors.success,
      ),
      StatMetricCard(
        label: 'Pending Tasks',
        value: data.pendingTaskCount.toString(),
        icon: Icons.checklist_rounded,
        accentColor: isDark ? AppColors.warningDark : AppColors.warning,
      ),
      StatMetricCard(
        label: 'Available Mentors',
        value: data.activeMentorCount.toString(),
        icon: Icons.people_outline_rounded,
        accentColor: isDark ? AppColors.primaryLight : AppColors.primary,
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
