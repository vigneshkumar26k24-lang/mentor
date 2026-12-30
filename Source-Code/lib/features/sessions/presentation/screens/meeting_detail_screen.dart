import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Displays comprehensive details for an individual mentorship meeting across
/// all lifecycle states (Upcoming, Pending, Completed, and Cancelled),
/// including schedule, mentor info, purpose, notes, cancellation reason,
/// linked agenda preview, and follow-up tasks summary.
class MeetingDetailScreen extends StatefulWidget {
  const MeetingDetailScreen({
    required this.sessionId,
    required this.sessionsController,
    required this.onBack,
    this.agendaController,
    this.tasksController,
    this.mentorsController,
    this.onOpenAgenda,
    this.onOpenTasks,
    this.onBookAgain,
    this.onSessionCancelled,
    super.key,
  });

  final String sessionId;
  final SessionsController sessionsController;
  final VoidCallback onBack;
  final AgendaController? agendaController;
  final TasksController? tasksController;
  final MentorsController? mentorsController;
  final ValueChanged<MentorshipSession>? onOpenAgenda;
  final ValueChanged<MentorshipSession>? onOpenTasks;
  final ValueChanged<String>? onBookAgain;
  final VoidCallback? onSessionCancelled;

  @override
  State<MeetingDetailScreen> createState() => _MeetingDetailScreenState();
}

class _MeetingDetailScreenState extends State<MeetingDetailScreen> {
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void didUpdateWidget(covariant MeetingDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sessionId != widget.sessionId) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    if (!mounted) {
      return;
    }
    if (widget.sessionsController.sessions == null &&
        !widget.sessionsController.isLoading) {
      await widget.sessionsController.loadSessions();
    }
    if (!mounted) {
      return;
    }
    final agenda = widget.agendaController;
    if (agenda != null && !agenda.isLoading) {
      unawaited(agenda.loadAgendaForSession(widget.sessionId));
    }
    final tasks = widget.tasksController;
    if (tasks != null && tasks.tasks == null && !tasks.isLoading) {
      unawaited(tasks.loadTasks());
    }
    final mentors = widget.mentorsController;
    if (mentors != null && mentors.mentors == null && !mentors.isLoading) {
      unawaited(mentors.loadMentors());
    }
  }

  Future<void> _copyMeetingLink(String link) async {
    await Clipboard.setData(ClipboardData(text: link));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Meeting link copied to clipboard.')),
    );
  }

  Future<void> _confirmCancel(MentorshipSession session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel Meeting?'),
        content: Text(
          'Cancel "${session.topic}" with ${session.mentorName} and release the reserved time slot?',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep Meeting'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancel Meeting'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _isCancelling = true);
    final result = await widget.sessionsController.cancelSession(session);
    if (!mounted) {
      return;
    }
    setState(() => _isCancelling = false);

    switch (result) {
      case Success<void>():
        widget.onSessionCancelled?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meeting cancelled and time slot released.'),
          ),
        );
      case ErrorResult<void>(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      widget.sessionsController,
      if (widget.agendaController != null) widget.agendaController!,
      if (widget.tasksController != null) widget.tasksController!,
      if (widget.mentorsController != null) widget.mentorsController!,
    ];

    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meeting Details'),
        leading: IconButton(
          tooltip: 'Back to meeting history',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
      ),
      body: ResponsiveContentContainer(
        maxWidth: 840,
        child: ListenableBuilder(
          listenable: Listenable.merge(listenables),
          builder: (context, _) {
            final sessionsController = widget.sessionsController;
            if (sessionsController.isLoading &&
                sessionsController.sessions == null) {
              return const Center(child: CircularProgressIndicator());
            }

            final session = sessionsController.findById(widget.sessionId);
            if (session == null) {
              return EmptyStateView(
                icon: Icons.event_busy_outlined,
                title: 'Meeting not found',
                message:
                    'This meeting record may have been removed or is unavailable.',
                actionLabel: 'Back to History',
                onAction: widget.onBack,
              );
            }

            final Mentor? mentor = session.mentorId.isNotEmpty
                ? widget.mentorsController?.findById(session.mentorId)
                : null;
            final MeetingAgenda? agenda =
                widget.agendaController?.agendaForSession(session.id);
            final List<MentorshipTask> linkedTasks =
                widget.tasksController?.tasksForSession(session.id) ??
                    const <MentorshipTask>[];

            final (statusTone, statusIcon) = switch (session.status) {
              SessionStatus.requested => (
                  AppStatusTone.warning,
                  Icons.hourglass_top_rounded,
                ),
              SessionStatus.upcoming => (
                  AppStatusTone.info,
                  Icons.schedule_rounded,
                ),
              SessionStatus.completed => (
                  AppStatusTone.success,
                  Icons.check_circle_rounded,
                ),
              SessionStatus.cancelled => (
                  AppStatusTone.error,
                  Icons.cancel_rounded,
                ),
            };

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // --- Header card ---
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            AppStatusBadge(
                              label: session.status.label,
                              tone: statusTone,
                              icon: statusIcon,
                            ),
                            if (agenda != null)
                              const AppStatusBadge(
                                label: 'Agenda Ready',
                                tone: AppStatusTone.neutral,
                                icon: Icons.fact_check_outlined,
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          session.topic,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const Divider(),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: <Widget>[
                            AppAvatar(
                              name: session.mentorName,
                              photoUrl: mentor?.photoUrl ?? '',
                              radius: 26,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    session.mentorName,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  Text(
                                    mentor != null
                                        ? '${mentor.role} • ${mentor.company}'
                                        : 'Assigned Mentor',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // --- Schedule & Logistics ---
                  const AppSectionHeader(
                    title: 'Schedule & Information',
                    subtitle: 'Date, duration, timestamps, and meeting link.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        _DetailRow(
                          icon: Icons.calendar_today_rounded,
                          label: 'Date',
                          value: DateFormatter.shortDate(session.scheduledAt),
                        ),
                        const Divider(),
                        _DetailRow(
                          icon: Icons.access_time_rounded,
                          label: 'Time & Duration',
                          value:
                              '${DateFormatter.time12Hour(session.scheduledAt)} – '
                              '${DateFormatter.time12Hour(session.endsAt)} '
                              '(${session.durationMinutes} min)',
                        ),
                        const Divider(),
                        _DetailRow(
                          icon: Icons.tag_rounded,
                          label: 'Meeting ID',
                          value: session.id,
                        ),
                        if (session.createdAt != null) ...<Widget>[
                          const Divider(),
                          _DetailRow(
                            icon: Icons.event_available_outlined,
                            label: 'Requested On',
                            value: DateFormatter.dateAndTime(session.createdAt!),
                          ),
                        ],
                        if (session.updatedAt != null) ...<Widget>[
                          const Divider(),
                          _DetailRow(
                            icon: Icons.update_rounded,
                            label: 'Last Updated',
                            value: DateFormatter.dateAndTime(session.updatedAt!),
                          ),
                        ],
                        if (session.meetingLink.isNotEmpty) ...<Widget>[
                          const Divider(),
                          _DetailRow(
                            icon: Icons.videocam_outlined,
                            label: 'Meeting Link',
                            value: session.meetingLink,
                            trailing: IconButton(
                              tooltip: 'Copy meeting link',
                              icon: const Icon(Icons.copy_rounded),
                              onPressed: () =>
                                  _copyMeetingLink(session.meetingLink),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // --- Purpose ---
                  if (session.purpose.isNotEmpty) ...<Widget>[
                    const AppSectionHeader(
                      title: 'Meeting Purpose',
                      subtitle: 'Why this session was scheduled.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Text(
                        session.purpose,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // --- Cancellation Reason ---
                  if (session.status == SessionStatus.cancelled &&
                      session.cancellationReason.isNotEmpty) ...<Widget>[
                    const AppSectionHeader(
                      title: 'Cancellation Details',
                      subtitle: 'Recorded reason for cancelling this meeting.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: (isDark ? AppColors.errorDark : AppColors.error)
                            .withAlpha(isDark ? 42 : 20),
                        borderRadius: AppRadius.lgBorder,
                        border: Border.all(
                          color: (isDark ? AppColors.errorDark : AppColors.error)
                              .withAlpha(isDark ? 120 : 80),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Icon(
                              Icons.info_outline_rounded,
                              color: isDark
                                  ? AppColors.errorDark
                                  : AppColors.error,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                session.cancellationReason,
                                style: theme.textTheme.bodyLarge,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // --- Meeting Summary / Notes ---
                  if (session.notes.isNotEmpty) ...<Widget>[
                    AppSectionHeader(
                      title: session.status == SessionStatus.completed
                          ? 'Meeting Summary & Outcomes'
                          : 'Session Notes',
                      subtitle: session.status == SessionStatus.completed
                          ? 'Key takeaways captured from this session.'
                          : 'Preparation notes for this meeting.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Text(
                        session.notes,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // --- Linked Agenda ---
                  if (widget.onOpenAgenda != null) ...<Widget>[
                    AppSectionHeader(
                      title: 'Meeting Agenda',
                      subtitle: agenda != null
                          ? '${agenda.discussionTopics.length} topic(s) • '
                              '${agenda.goals.length} goal(s) • '
                              '${agenda.questions.length} question(s)'
                          : 'Prepare discussion topics, goals, and questions.',
                      actionLabel: agenda != null ? 'View' : 'Create',
                      onActionPressed: () => widget.onOpenAgenda!(session),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      onTap: () => widget.onOpenAgenda!(session),
                      child: agenda == null
                          ? Text(
                              'No agenda has been saved for this meeting yet.',
                              style: theme.textTheme.bodyMedium,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                for (var i = 0;
                                    i < agenda.discussionTopics.take(2).length;
                                    i++) ...<Widget>[
                                  Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.forum_outlined,
                                        size: 18,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          agenda.discussionTopics[i],
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (i <
                                      agenda.discussionTopics.take(2).length -
                                          1)
                                    const SizedBox(height: AppSpacing.xs),
                                ],
                                if (agenda.discussionTopics.length > 2) ...<Widget>[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '+${agenda.discussionTopics.length - 2} more topic(s)',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // --- Linked Follow-up Tasks ---
                  if (widget.onOpenTasks != null) ...<Widget>[
                    AppSectionHeader(
                      title: 'Follow-up Tasks',
                      subtitle: linkedTasks.isEmpty
                          ? 'No action items linked to this meeting yet.'
                          : '${linkedTasks.length} linked action item(s).',
                      actionLabel: 'Manage',
                      onActionPressed: () => widget.onOpenTasks!(session),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      onTap: () => widget.onOpenTasks!(session),
                      child: linkedTasks.isEmpty
                          ? Text(
                              'Tap to create or view follow-up tasks from this meeting.',
                              style: theme.textTheme.bodyMedium,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                for (var i = 0;
                                    i < linkedTasks.take(3).length;
                                    i++) ...<Widget>[
                                  Row(
                                    children: <Widget>[
                                      Icon(
                                        linkedTasks[i].status ==
                                                TaskStatus.completed
                                            ? Icons.check_circle_rounded
                                            : Icons.radio_button_unchecked,
                                        size: 18,
                                        color: linkedTasks[i].status ==
                                                TaskStatus.completed
                                            ? (isDark
                                                ? AppColors.successDark
                                                : AppColors.success)
                                            : theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Text(
                                          linkedTasks[i].title,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Text(
                                        linkedTasks[i].status.label,
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                  if (i < linkedTasks.take(3).length - 1)
                                    const SizedBox(height: AppSpacing.sm),
                                ],
                              ],
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // --- Actions ---
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: <Widget>[
                      if (session.blocksAvailability)
                        SizedBox(
                          width: isMobile ? double.infinity : null,
                          child: AppButton(
                            label: 'Cancel Meeting',
                            icon: Icons.cancel_outlined,
                            variant: AppButtonVariant.outlined,
                            isLarge: true,
                            isLoading: _isCancelling,
                            onPressed: _isCancelling
                                ? null
                                : () => _confirmCancel(session),
                          ),
                        ),
                      if (!session.blocksAvailability &&
                          widget.onBookAgain != null &&
                          session.mentorId.isNotEmpty)
                        SizedBox(
                          width: isMobile ? double.infinity : null,
                          child: AppButton(
                            label: 'Book Again',
                            icon: Icons.calendar_today_rounded,
                            variant: AppButtonVariant.primary,
                            isLarge: true,
                            onPressed: () =>
                                widget.onBookAgain!(session.mentorId),
                          ),
                        ),
                      SizedBox(
                        width: isMobile ? double.infinity : null,
                        child: AppButton(
                          label: 'Back to History',
                          variant: session.blocksAvailability
                              ? AppButtonVariant.primary
                              : AppButtonVariant.outlined,
                          isLarge: true,
                          onPressed: widget.onBack,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Icon(icon, color: theme.colorScheme.primary, size: 22),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: theme.textTheme.labelSmall),
                Text(value, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
