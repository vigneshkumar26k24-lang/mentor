import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/widgets/session_card.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin meeting administration screen supporting viewing all requests,
/// approving, rejecting, rescheduling, and cancelling bookings with automatic
/// user notifications.
class AdminSessionsScreen extends StatefulWidget {
  const AdminSessionsScreen({
    required this.controller,
    this.adminController,
    super.key,
  });

  final SessionsController controller;
  final AdminController? adminController;

  @override
  State<AdminSessionsScreen> createState() => _AdminSessionsScreenState();
}

class _AdminSessionsScreenState extends State<AdminSessionsScreen> {
  SessionStatus? _statusFilter;
  final Map<String, MentorshipSession> _localOverrides =
      <String, MentorshipSession>{};

  @override
  void initState() {
    super.initState();
    if (widget.controller.sessions == null && !widget.controller.isLoading) {
      widget.controller.loadSessions();
    }
  }

  List<MentorshipSession> _applyOverrides(List<MentorshipSession> sessions) {
    final mapped = sessions.map((s) => _localOverrides[s.id] ?? s);
    if (_statusFilter == null) {
      return mapped.toList();
    }
    return mapped.where((s) => s.status == _statusFilter).toList();
  }

  Future<void> _approve(MentorshipSession session) async {
    await widget.adminController?.approveMeeting(session);
    if (!mounted) {
      return;
    }
    setState(() {
      _localOverrides[session.id] = session.copyWith(
        status: SessionStatus.upcoming,
        updatedAt: DateTime.now(),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Approved "${session.topic}". User notified.'),
      ),
    );
  }

  Future<void> _reject(MentorshipSession session) async {
    await widget.adminController?.rejectMeeting(session);
    if (!mounted) {
      return;
    }
    setState(() {
      _localOverrides[session.id] = session.copyWith(
        status: SessionStatus.cancelled,
        cancellationReason: 'Booking request was declined by an administrator.',
        updatedAt: DateTime.now(),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Rejected "${session.topic}". User notified.'),
      ),
    );
  }

  Future<void> _reschedule(MentorshipSession session) async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: session.scheduledAt.isAfter(now)
          ? session.scheduledAt
          : now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
      helpText: 'Select new meeting date',
    );
    if (pickedDate == null || !mounted) {
      return;
    }
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(session.scheduledAt),
      helpText: 'Select new meeting time',
    );
    if (pickedTime == null || !mounted) {
      return;
    }
    final newDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    await widget.adminController?.rescheduleMeeting(
      session,
      newScheduledAt: newDateTime,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _localOverrides[session.id] = session.copyWith(
        scheduledAt: newDateTime,
        status: SessionStatus.upcoming,
        updatedAt: DateTime.now(),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Rescheduled "${session.topic}". User notified.'),
      ),
    );
  }

  Future<void> _cancel(MentorshipSession session) async {
    await widget.adminController?.cancelMeeting(session);
    if (!mounted) {
      return;
    }
    setState(() {
      _localOverrides[session.id] = session.copyWith(
        status: SessionStatus.cancelled,
        cancellationReason: 'Cancelled by an administrator.',
        updatedAt: DateTime.now(),
      );
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Cancelled "${session.topic}". User notified.'),
      ),
    );
  }

  Future<void> _openActionsSheet(MentorshipSession session) async {
    await showModalBottomSheet<void>(
      context: context,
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
                Text(session.topic, style: theme.textTheme.headlineSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'with ${session.mentorName} • ${session.status.label}',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    if (session.status == SessionStatus.requested)
                      AppButton(
                        label: 'Approve',
                        icon: Icons.check_circle_outline_rounded,
                        variant: AppButtonVariant.primary,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _approve(session);
                        },
                      ),
                    if (session.status == SessionStatus.requested)
                      AppButton(
                        label: 'Reject',
                        icon: Icons.thumb_down_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _reject(session);
                        },
                      ),
                    if (session.blocksAvailability)
                      AppButton(
                        label: 'Reschedule',
                        icon: Icons.edit_calendar_rounded,
                        variant: AppButtonVariant.tonal,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _reschedule(session);
                        },
                      ),
                    if (session.blocksAvailability)
                      AppButton(
                        label: 'Cancel',
                        icon: Icons.cancel_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: () {
                          Navigator.of(sheetContext).pop();
                          _cancel(session);
                        },
                      ),
                    AppButton(
                      label: 'Close',
                      variant: AppButtonVariant.text,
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
            title: 'Meeting Administration',
            subtitle:
                'Approve or reject requests, reschedule meetings, and cancel bookings.',
          ),
          const SizedBox(height: AppSpacing.md),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                ChoiceChip(
                  label: const Text('All'),
                  selected: _statusFilter == null,
                  onSelected: (_) => setState(() => _statusFilter = null),
                ),
                for (final status in const <SessionStatus>[
                  SessionStatus.requested,
                  SessionStatus.upcoming,
                  SessionStatus.completed,
                  SessionStatus.cancelled,
                ]) ...<Widget>[
                  const SizedBox(width: AppSpacing.sm),
                  ChoiceChip(
                    label: Text(status.label),
                    selected: _statusFilter == status,
                    onSelected: (_) => setState(() => _statusFilter = status),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                final sessions = widget.controller.sessions;
                final filtered =
                    sessions != null ? _applyOverrides(sessions) : null;
                return AsyncStateView<List<MentorshipSession>>(
                  isLoading: widget.controller.isLoading,
                  data: filtered,
                  errorMessage: widget.controller.errorMessage,
                  isEmpty: filtered != null && filtered.isEmpty,
                  emptyIcon: Icons.event_busy_outlined,
                  emptyTitle: 'No matching meetings',
                  emptyMessage:
                      'Try clearing your status filter to see all meetings.',
                  onRetry: () {
                    setState(() => _statusFilter = null);
                    widget.controller.loadSessions();
                  },
                  builder: (context, items) {
                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final session = items[index];
                        return SessionCard(
                          session: session,
                          onTap: () => _openActionsSheet(session),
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
