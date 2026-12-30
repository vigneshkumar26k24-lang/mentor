import 'package:flutter/material.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Displays an individual mentorship meeting agenda with its discussion topics,
/// goals, questions, and preparation notes, plus actions to create, edit, or
/// delete it.
class MeetingAgendaScreen extends StatefulWidget {
  const MeetingAgendaScreen({
    required this.sessionId,
    required this.agendaController,
    required this.sessionsController,
    required this.onBack,
    required this.onEditAgenda,
    super.key,
  });

  final String sessionId;
  final AgendaController agendaController;
  final SessionsController sessionsController;
  final VoidCallback onBack;
  final VoidCallback onEditAgenda;

  @override
  State<MeetingAgendaScreen> createState() => _MeetingAgendaScreenState();
}

class _MeetingAgendaScreenState extends State<MeetingAgendaScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  @override
  void didUpdateWidget(covariant MeetingAgendaScreen oldWidget) {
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
    await widget.agendaController.loadAgendaForSession(widget.sessionId);
  }

  MentorshipSession? _findSession() {
    final sessions = widget.sessionsController.sessions;
    if (sessions == null) {
      return null;
    }
    for (final session in sessions) {
      if (session.id == widget.sessionId) {
        return session;
      }
    }
    return null;
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Meeting Agenda?'),
        content: const Text(
          'This removes all discussion topics, goals, and questions for this meeting.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep Agenda'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final result = await widget.agendaController.deleteAgenda(widget.sessionId);
    if (!mounted) {
      return;
    }
    switch (result) {
      case Success<void>():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Meeting agenda deleted.')),
        );
      case ErrorResult<void>(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meeting Agenda'),
        leading: IconButton(
          tooltip: 'Back to sessions',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
      ),
      body: ResponsiveContentContainer(
        maxWidth: 820,
        child: ListenableBuilder(
          listenable: Listenable.merge(<Listenable>[
            widget.agendaController,
            widget.sessionsController,
          ]),
          builder: (context, _) {
            final controller = widget.agendaController;
            final session = _findSession();
            final agenda = controller.loadedSessionId == widget.sessionId
                ? controller.currentAgenda
                : controller.agendaForSession(widget.sessionId);

            if (controller.isLoading && agenda == null) {
              return const Center(child: CircularProgressIndicator());
            }

            if (controller.errorMessage != null && agenda == null) {
              return EmptyStateView(
                icon: Icons.error_outline_rounded,
                title: 'Unable to load agenda',
                message: controller.errorMessage!,
                actionLabel: 'Retry',
                onAction: _loadData,
              );
            }

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (session != null || agenda != null)
                    _MeetingSummaryCard(session: session, agenda: agenda),
                  const SizedBox(height: AppSpacing.xl),
                  if (agenda == null)
                    EmptyStateView(
                      icon: Icons.playlist_add_rounded,
                      title: 'No agenda created yet',
                      message:
                          'Add discussion topics, goals, and questions ahead of time so your mentorship call stays focused.',
                      actionLabel: 'Create Agenda',
                      onAction: widget.onEditAgenda,
                    )
                  else ...<Widget>[
                    _AgendaReadOnlySection(
                      title: 'Discussion Topics',
                      subtitle: 'Key items to cover during the meeting.',
                      icon: Icons.forum_outlined,
                      accentColor: theme.colorScheme.primary,
                      items: agenda.discussionTopics,
                      emptyText: 'No discussion topics added yet.',
                      numbered: true,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _AgendaReadOnlySection(
                      title: 'Meeting Goals',
                      subtitle: 'Outcomes you want to achieve.',
                      icon: Icons.flag_outlined,
                      accentColor: theme.brightness == Brightness.dark
                          ? AppColors.successDark
                          : AppColors.success,
                      items: agenda.goals,
                      emptyText: 'No goals added yet.',
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    _AgendaReadOnlySection(
                      title: 'Questions to Ask',
                      subtitle: 'Specific questions for your mentor.',
                      icon: Icons.help_outline_rounded,
                      accentColor: theme.brightness == Brightness.dark
                          ? AppColors.secondaryLight
                          : AppColors.secondary,
                      items: agenda.questions,
                      emptyText: 'No questions added yet.',
                    ),
                    if (agenda.notes.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.xl),
                      const AppSectionHeader(
                        title: 'Additional Notes',
                        subtitle: 'Links or context to share before the call.',
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        child: Text(
                          agenda.notes,
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: <Widget>[
                        SizedBox(
                          width: isMobile ? double.infinity : null,
                          child: AppButton(
                            label: 'Edit Agenda',
                            icon: Icons.edit_outlined,
                            variant: AppButtonVariant.primary,
                            isLarge: true,
                            onPressed: widget.onEditAgenda,
                          ),
                        ),
                        SizedBox(
                          width: isMobile ? double.infinity : null,
                          child: AppButton(
                            label: 'Delete Agenda',
                            icon: Icons.delete_outline_rounded,
                            variant: AppButtonVariant.outlined,
                            isLarge: true,
                            isLoading: controller.isSaving,
                            onPressed:
                                controller.isSaving ? null : _confirmDelete,
                          ),
                        ),
                      ],
                    ),
                  ],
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

class _MeetingSummaryCard extends StatelessWidget {
  const _MeetingSummaryCard({
    required this.session,
    required this.agenda,
  });

  final MentorshipSession? session;
  final MeetingAgenda? agenda;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = agenda?.title ?? session?.topic ?? 'Meeting Agenda';
    final mentorName = (session?.mentorName.isNotEmpty ?? false)
        ? session!.mentorName
        : (agenda?.mentorName ?? '');
    final meetingDate = session?.scheduledAt ?? agenda?.meetingDate;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              AppStatusBadge(
                label: agenda != null
                    ? '${agenda!.itemCount} agenda item(s)'
                    : 'Not Prepared Yet',
                tone: agenda != null
                    ? AppStatusTone.success
                    : AppStatusTone.warning,
                icon: agenda != null
                    ? Icons.fact_check_outlined
                    : Icons.edit_note_rounded,
              ),
              if (agenda != null)
                AppStatusBadge(
                  label:
                      'Updated ${DateFormatter.shortDate(agenda!.updatedAt)}',
                  tone: AppStatusTone.info,
                  icon: Icons.update_rounded,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(title, style: theme.textTheme.headlineSmall),
          if (mentorName.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'with $mentorName',
              style: theme.textTheme.bodyLarge,
            ),
          ],
          if (meetingDate != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: <Widget>[
                Icon(
                  Icons.access_time_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  session != null
                      ? '${DateFormatter.dateAndTime(meetingDate)} (${session!.durationMinutes} min)'
                      : DateFormatter.dateAndTime(meetingDate),
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AgendaReadOnlySection extends StatelessWidget {
  const _AgendaReadOnlySection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.items,
    required this.emptyText,
    this.numbered = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final List<String> items;
  final String emptyText;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppSectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: items.isEmpty
              ? Text(emptyText, style: theme.textTheme.bodyMedium)
              : Column(
                  children: <Widget>[
                    for (var i = 0; i < items.length; i++) ...<Widget>[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: accentColor.withAlpha(28),
                                borderRadius: AppRadius.smBorder,
                              ),
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: Center(
                                  child: numbered
                                      ? Text(
                                          '${i + 1}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(color: accentColor),
                                        )
                                      : Icon(icon, size: 18, color: accentColor),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  items[i],
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < items.length - 1) const Divider(),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
