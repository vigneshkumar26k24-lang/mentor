import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/meeting_history_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin reports and analytics screen covering meeting statistics, mentor
/// performance, user activity, task completion, date filters, charts, and
/// exportable CSV reports.
class AdminReportsScreen extends StatefulWidget {
  const AdminReportsScreen({
    required this.adminController,
    required this.mentorsController,
    required this.sessionsController,
    this.tasksController,
    this.onBack,
    super.key,
  });

  final AdminController adminController;
  final MentorsController mentorsController;
  final SessionsController sessionsController;
  final TasksController? tasksController;
  final VoidCallback? onBack;

  @override
  State<AdminReportsScreen> createState() => _AdminReportsScreenState();
}

class _AdminReportsScreenState extends State<AdminReportsScreen> {
  MeetingDateRangeFilter _dateRange = MeetingDateRangeFilter.all;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.adminController.startLiveSync();
      if (widget.mentorsController.mentors == null &&
          !widget.mentorsController.isLoading) {
        widget.mentorsController.loadMentors();
      }
      if (widget.sessionsController.sessions == null &&
          !widget.sessionsController.isLoading) {
        widget.sessionsController.loadSessions();
      }
      final tasks = widget.tasksController;
      if (tasks != null && tasks.tasks == null && !tasks.isLoading) {
        tasks.loadTasks();
      }
    });
  }

  List<MentorshipSession> _filterSessions(List<MentorshipSession> sessions) {
    final span = _dateRange.span;
    if (span == null) {
      return sessions;
    }
    final cutoff = DateTime.now().subtract(span);
    return sessions.where((s) => !s.scheduledAt.isBefore(cutoff)).toList();
  }

  Future<void> _exportCsv(String title, String csv) async {
    await Clipboard.setData(ClipboardData(text: csv));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title copied to clipboard as CSV.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final listenables = <Listenable>[
      widget.adminController,
      widget.mentorsController,
      widget.sessionsController,
      if (widget.tasksController != null) widget.tasksController!,
    ];

    final content = ResponsiveContentContainer(
      maxWidth: 960,
      child: ListenableBuilder(
        listenable: Listenable.merge(listenables),
        builder: (context, _) {
          final mentors =
              widget.mentorsController.mentors ?? const <Mentor>[];
          final allSessions = widget.sessionsController.sessions ??
              const <MentorshipSession>[];
          final sessions = _filterSessions(allSessions);
          final users = widget.adminController.users;
          final tasks = widget.tasksController;

          final upcoming = sessions
              .where((s) => s.status == SessionStatus.upcoming)
              .length;
          final pending = sessions
              .where((s) => s.status == SessionStatus.requested)
              .length;
          final completed = sessions
              .where((s) => s.status == SessionStatus.completed)
              .length;
          final cancelled = sessions
              .where((s) => s.status == SessionStatus.cancelled)
              .length;

          final maxBar = <int>[upcoming, pending, completed, cancelled]
              .reduce((a, b) => a > b ? a : b);
          final maxY = (maxBar < 4 ? 4 : maxBar + 2).toDouble();

          final activeUsers = users.where((u) => u.isActive).length;
          final inactiveUsers = users.length - activeUsers;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const AppSectionHeader(
                  title: 'Reports & Analytics',
                  subtitle:
                      'Meeting statistics, mentor performance, user activity, and task completion.',
                ),
                const SizedBox(height: AppSpacing.md),

                // --- Date range filter & export ---
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    for (final range in MeetingDateRangeFilter.values)
                      ChoiceChip(
                        label: Text(range.label),
                        selected: _dateRange == range,
                        onSelected: (_) => setState(() => _dateRange = range),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    AppButton(
                      label: 'Export Meetings CSV',
                      icon: Icons.download_rounded,
                      variant: AppButtonVariant.primary,
                      onPressed: () => _exportCsv(
                        'Meetings Report',
                        widget.adminController
                            .buildMeetingsCsvReport(sessions),
                      ),
                    ),
                    AppButton(
                      label: 'Export Mentors CSV',
                      icon: Icons.download_outlined,
                      variant: AppButtonVariant.outlined,
                      onPressed: () => _exportCsv(
                        'Mentors Report',
                        widget.adminController.buildMentorsCsvReport(mentors),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                // --- Meeting Statistics Chart ---
                const AppSectionHeader(
                  title: 'Meeting Statistics',
                  subtitle: 'Distribution by status for the selected window.',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: SizedBox(
                    height: 220,
                    child: BarChart(
                      BarChartData(
                        maxY: maxY,
                        gridData: const FlGridData(show: true),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, _) {
                                final label = switch (value.toInt()) {
                                  0 => 'Upcoming',
                                  1 => 'Pending',
                                  2 => 'Completed',
                                  _ => 'Cancelled',
                                };
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    label,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: <BarChartGroupData>[
                          _bar(0, upcoming.toDouble(),
                              isDark ? AppColors.infoDark : AppColors.info),
                          _bar(
                              1,
                              pending.toDouble(),
                              isDark
                                  ? AppColors.warningDark
                                  : AppColors.warning),
                          _bar(
                              2,
                              completed.toDouble(),
                              isDark
                                  ? AppColors.successDark
                                  : AppColors.success),
                          _bar(3, cancelled.toDouble(),
                              isDark ? AppColors.errorDark : AppColors.error),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // --- User Activity Summary ---
                const AppSectionHeader(
                  title: 'User Activity',
                  subtitle: 'Account health across active and inactive users.',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    children: <Widget>[
                      AppStatusBadge(
                        label: '${users.length} Total Users',
                        tone: AppStatusTone.info,
                        icon: Icons.people_outline_rounded,
                      ),
                      AppStatusBadge(
                        label: '$activeUsers Active',
                        tone: AppStatusTone.success,
                        icon: Icons.check_circle_rounded,
                      ),
                      AppStatusBadge(
                        label: '$inactiveUsers Inactive',
                        tone: AppStatusTone.warning,
                        icon: Icons.pause_circle_outline_rounded,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // --- Task Completion ---
                const AppSectionHeader(
                  title: 'Task Completion',
                  subtitle: 'Follow-up action item completion across the platform.',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${((tasks?.completionRate ?? 0) * 100).round()}% Completed '
                        '(${tasks?.completedCount ?? 0} of ${tasks?.totalCount ?? 0} tasks)',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: AppRadius.fullBorder,
                        child: LinearProgressIndicator(
                          value: tasks?.completionRate ?? 0,
                          minHeight: 10,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.xs,
                        children: <Widget>[
                          AppStatusBadge(
                            label: '${tasks?.pendingCount ?? 0} Pending',
                            tone: AppStatusTone.warning,
                          ),
                          AppStatusBadge(
                            label: '${tasks?.inProgressCount ?? 0} In Progress',
                            tone: AppStatusTone.info,
                          ),
                          AppStatusBadge(
                            label: '${tasks?.completedCount ?? 0} Completed',
                            tone: AppStatusTone.success,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                // --- Mentor Performance ---
                const AppSectionHeader(
                  title: 'Mentor Performance',
                  subtitle: 'Ratings, completed sessions, and approval status.',
                ),
                const SizedBox(height: AppSpacing.md),
                if (mentors.isEmpty)
                  AppCard(
                    child: Text(
                      'No mentor performance data available.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        for (var i = 0; i < mentors.length; i++) ...<Widget>[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Text(
                                        mentors[i].name,
                                        style: theme.textTheme.titleSmall,
                                      ),
                                      Text(
                                        '${mentors[i].sessionsCompleted} sessions • '
                                        'Rating ${mentors[i].rating.toStringAsFixed(1)}',
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                AppStatusBadge(
                                  label: mentors[i].isAvailable
                                      ? 'Approved'
                                      : 'Inactive',
                                  tone: mentors[i].isAvailable
                                      ? AppStatusTone.success
                                      : AppStatusTone.warning,
                                ),
                              ],
                            ),
                          ),
                          if (i < mentors.length - 1) const Divider(),
                        ],
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.xxl),
              ],
            ),
          );
        },
      ),
    );

    if (widget.onBack != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Reports & Analytics'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: widget.onBack,
          ),
        ),
        body: content,
      );
    }

    return content;
  }

  BarChartGroupData _bar(int x, double y, Color color) {
    return BarChartGroupData(
      x: x,
      barRods: <BarChartRodData>[
        BarChartRodData(
          toY: y,
          color: color,
          width: 28,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }
}
