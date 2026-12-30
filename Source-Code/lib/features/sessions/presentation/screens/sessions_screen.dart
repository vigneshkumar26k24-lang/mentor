import 'package:flutter/material.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/widgets/session_card.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Displays scheduled, requested, and completed mentorship sessions with quick
/// access to book a new mentor meeting or inspect/cancel existing requests.
class SessionsScreen extends StatefulWidget {
  const SessionsScreen({
    required this.controller,
    this.agendaController,
    this.onBookMeeting,
    this.onOpenHistory,
    this.onOpenMeetingDetail,
    this.onOpenAgenda,
    this.onOpenTasks,
    this.onSessionCancelled,
    super.key,
  });

  final SessionsController controller;
  final AgendaController? agendaController;
  final VoidCallback? onBookMeeting;
  final VoidCallback? onOpenHistory;
  final ValueChanged<MentorshipSession>? onOpenMeetingDetail;
  final ValueChanged<MentorshipSession>? onOpenAgenda;
  final ValueChanged<MentorshipSession>? onOpenTasks;
  final VoidCallback? onSessionCancelled;

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.sessions == null && !widget.controller.isLoading) {
      widget.controller.loadSessions();
    }
    final agendas = widget.agendaController;
    if (agendas != null &&
        agendas.agendasBySessionId.isEmpty &&
        !agendas.isLoading) {
      agendas.loadAllAgendas();
    }
  }

  Future<void> _showSessionDetails(MentorshipSession session) async {
    final (statusLabel, statusTone) = switch (session.status) {
      SessionStatus.requested => (session.status.label, AppStatusTone.warning),
      SessionStatus.upcoming => (session.status.label, AppStatusTone.info),
      SessionStatus.completed => (session.status.label, AppStatusTone.success),
      SessionStatus.cancelled => (session.status.label, AppStatusTone.error),
    };

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppStatusBadge(label: statusLabel, tone: statusTone),
                const SizedBox(height: AppSpacing.md),
                Text(session.topic, style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.person_outline_rounded,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      session.mentorName,
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.access_time_rounded,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      '${DateFormatter.dateAndTime(session.scheduledAt)} (${session.durationMinutes} min)',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ],
                ),
                if (session.purpose.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  Text('Meeting Purpose', style: theme.textTheme.titleSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(session.purpose, style: theme.textTheme.bodyLarge),
                ],
                const SizedBox(height: AppSpacing.xl),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    if (widget.onOpenMeetingDetail != null)
                      AppButton(
                        label: 'View Details',
                        icon: Icons.info_outline_rounded,
                        variant: AppButtonVariant.primary,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          widget.onOpenMeetingDetail!(session);
                        },
                      ),
                    if (widget.onOpenAgenda != null)
                      AppButton(
                        label: (widget.agendaController?.hasAgenda(session.id) ??
                                false)
                            ? 'View Agenda'
                            : 'Create Agenda',
                        icon: Icons.fact_check_outlined,
                        variant: AppButtonVariant.tonal,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          widget.onOpenAgenda!(session);
                        },
                      ),
                    if (widget.onOpenTasks != null)
                      AppButton(
                        label: 'Follow-up Tasks',
                        icon: Icons.checklist_rounded,
                        variant: AppButtonVariant.outlined,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          widget.onOpenTasks!(session);
                        },
                      ),
                    if (session.blocksAvailability)
                      AppButton(
                        label: 'Cancel Meeting',
                        icon: Icons.cancel_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: () async {
                          Navigator.of(sheetContext).pop();
                          final result =
                              await widget.controller.cancelSession(session);
                          if (!mounted) {
                            return;
                          }
                          switch (result) {
                            case Success<void>():
                              widget.onSessionCancelled?.call();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Meeting cancelled and time slot released.',
                                  ),
                                ),
                              );
                            case ErrorResult<void>(:final failure):
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(failure.message)),
                              );
                          }
                        },
                      ),
                    AppButton(
                      label: 'Close',
                      variant: AppButtonVariant.primary,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const AppSectionHeader(
            title: 'Your Sessions',
            subtitle:
                'Track meeting requests, upcoming calls, and past mentorship notes.',
          ),
          if (widget.onBookMeeting != null || widget.onOpenHistory != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              children: <Widget>[
                if (widget.onBookMeeting != null)
                  AppButton(
                    label: 'Request a Mentor Meeting',
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.primary,
                    onPressed: widget.onBookMeeting,
                  ),
                if (widget.onOpenHistory != null)
                  AppButton(
                    label: 'Meeting History',
                    icon: Icons.history_rounded,
                    variant: AppButtonVariant.outlined,
                    onPressed: widget.onOpenHistory,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.agendaController != null
                  ? Listenable.merge(<Listenable>[
                      widget.controller,
                      widget.agendaController!,
                    ])
                  : widget.controller,
              builder: (context, _) {
                final sessions = widget.controller.sessions;
                return AsyncStateView<List<MentorshipSession>>(
                  isLoading: widget.controller.isLoading,
                  data: sessions,
                  errorMessage: widget.controller.errorMessage,
                  isEmpty: sessions != null && sessions.isEmpty,
                  emptyIcon: Icons.calendar_today_outlined,
                  emptyTitle: 'No sessions scheduled',
                  emptyMessage:
                      'Request a mentor meeting to reserve your first time slot.',
                  onRetry: widget.controller.loadSessions,
                  builder: (context, items) {
                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final session = items[index];
                        final hasAgenda =
                            widget.agendaController?.hasAgenda(session.id) ??
                                false;
                        return SessionCard(
                          session: session,
                          hasAgenda: hasAgenda,
                          onTap: () => _showSessionDetails(session),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
