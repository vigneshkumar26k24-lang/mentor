import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/home/presentation/widgets/progress_chart_card.dart';
import 'package:mentorio/features/home/presentation/widgets/quick_action_card.dart';
import 'package:mentorio/features/home/presentation/widgets/stat_metric_card.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin overview dashboard showing live platform statistics:
/// total users, mentors, meetings, pending requests, and completed sessions.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    required this.onManageUsers,
    required this.onManageMentors,
    required this.onManageSessions,
    this.onOpenReports,
    this.adminController,
    this.mentorsController,
    this.sessionsController,
    super.key,
  });

  final VoidCallback onManageUsers;
  final VoidCallback onManageMentors;
  final VoidCallback onManageSessions;
  final VoidCallback? onOpenReports;
  final AdminController? adminController;
  final MentorsController? mentorsController;
  final SessionsController? sessionsController;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.adminController?.startLiveSync();
      final mentors = widget.mentorsController;
      if (mentors != null && mentors.mentors == null && !mentors.isLoading) {
        mentors.loadMentors();
      }
      final sessions = widget.sessionsController;
      if (sessions != null && sessions.sessions == null && !sessions.isLoading) {
        sessions.loadSessions();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenType = Responsive.of(context);
    final columns = switch (screenType) {
      DeviceScreenType.desktop => 5,
      DeviceScreenType.tablet => 2,
      DeviceScreenType.mobile => 1,
    };

    final listenables = <Listenable>[
      if (widget.adminController != null) widget.adminController!,
      if (widget.mentorsController != null) widget.mentorsController!,
      if (widget.sessionsController != null) widget.sessionsController!,
    ];

    return ResponsiveContentContainer(
      child: listenables.isEmpty
          ? _buildBody(context, isDark, screenType, columns, 5, 4, 5, 1, 1, false)
          : ListenableBuilder(
              listenable: Listenable.merge(listenables),
              builder: (context, _) {
                final mentors =
                    widget.mentorsController?.mentors ?? const <Mentor>[];
                final sessions = widget.sessionsController?.sessions ??
                    const <MentorshipSession>[];
                final stats = widget.adminController?.computeStats(
                  fallbackMentors: mentors,
                  fallbackSessions: sessions,
                );
                return _buildBody(
                  context,
                  isDark,
                  screenType,
                  columns,
                  stats?.totalUsers ?? 0,
                  stats?.totalMentors ?? mentors.length,
                  stats?.totalMeetings ?? sessions.length,
                  stats?.pendingRequests ??
                      sessions
                          .where((s) => s.status == SessionStatus.requested)
                          .length,
                  stats?.completedSessions ??
                      sessions
                          .where((s) => s.status == SessionStatus.completed)
                          .length,
                  stats?.isLiveFirebase ?? false,
                );
              },
            ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    bool isDark,
    DeviceScreenType screenType,
    int columns,
    int totalUsers,
    int totalMentors,
    int totalMeetings,
    int pendingRequests,
    int completedSessions,
    bool isLiveFirebase,
  ) {
    final theme = Theme.of(context);

    final metrics = <Widget>[
      StatMetricCard(
        label: 'Total Users',
        value: '$totalUsers',
        icon: Icons.people_rounded,
        accentColor: isDark ? AppColors.primaryLight : AppColors.primary,
      ),
      StatMetricCard(
        label: 'Total Mentors',
        value: '$totalMentors',
        icon: Icons.workspace_premium_rounded,
        accentColor: isDark ? AppColors.secondaryLight : AppColors.secondary,
      ),
      StatMetricCard(
        label: 'Total Meetings',
        value: '$totalMeetings',
        icon: Icons.calendar_month_rounded,
        accentColor: isDark ? AppColors.infoDark : AppColors.info,
      ),
      StatMetricCard(
        label: 'Pending Requests',
        value: '$pendingRequests',
        icon: Icons.pending_actions_rounded,
        accentColor: isDark ? AppColors.warningDark : AppColors.warning,
      ),
      StatMetricCard(
        label: 'Completed Sessions',
        value: '$completedSessions',
        icon: Icons.task_alt_rounded,
        accentColor: isDark ? AppColors.successDark : AppColors.success,
      ),
    ];

    return SingleChildScrollView(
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
                            isLiveFirebase ? 'Live Firestore' : 'Demo Data',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Admin Portal',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Monitor live metrics, manage users and mentors, approve bookings, and export analytics.',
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
            subtitle: 'Live statistics across Mentorio operations.',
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
                    (constraints.maxWidth - spacing * (columns - 1)) / columns;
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
            subtitle: 'Search, filter, activate/deactivate, and update roles',
            icon: Icons.manage_accounts_rounded,
            onTap: widget.onManageUsers,
          ),
          const SizedBox(height: AppSpacing.md),
          QuickActionCard(
            title: 'Manage Mentors',
            subtitle: 'Add, edit, approve, and manage mentor profiles',
            icon: Icons.verified_user_rounded,
            onTap: widget.onManageMentors,
          ),
          const SizedBox(height: AppSpacing.md),
          QuickActionCard(
            title: 'Manage Meetings',
            subtitle: 'Approve, reject, reschedule, or cancel bookings',
            icon: Icons.calendar_view_week_rounded,
            onTap: widget.onManageSessions,
          ),
          if (widget.onOpenReports != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            QuickActionCard(
              title: 'Reports & Analytics',
              subtitle: 'View charts, mentor performance, and export CSV',
              icon: Icons.analytics_outlined,
              onTap: widget.onOpenReports!,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}
