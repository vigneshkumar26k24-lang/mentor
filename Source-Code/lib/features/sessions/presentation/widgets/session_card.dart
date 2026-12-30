import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';

/// Responsive, high-contrast card displaying a mentorship session.
class SessionCard extends StatelessWidget {
  const SessionCard({
    required this.session,
    this.hasAgenda = false,
    this.onTap,
    super.key,
  });

  final MentorshipSession session;
  final bool hasAgenda;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, tone) = switch (session.status) {
      SessionStatus.requested => (session.status.label, AppStatusTone.warning),
      SessionStatus.upcoming => (session.status.label, AppStatusTone.info),
      SessionStatus.completed => (session.status.label, AppStatusTone.success),
      SessionStatus.cancelled => (session.status.label, AppStatusTone.error),
    };

    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withAlpha(26),
              borderRadius: AppRadius.mdBorder,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Icon(
                Icons.event_note_rounded,
                size: AppTouchTargets.largeIconSize,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  session.topic,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'with ${session.mentorName} • ${session.durationMinutes} min',
                  style: theme.textTheme.bodyMedium,
                ),
                if (session.purpose.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    session.purpose,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Icon(
                          Icons.access_time_rounded,
                          size: 18,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          DateFormatter.dateAndTime(session.scheduledAt),
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                    AppStatusBadge(label: label, tone: tone),
                    if (hasAgenda)
                      const AppStatusBadge(
                        label: 'Agenda',
                        tone: AppStatusTone.neutral,
                        icon: Icons.fact_check_outlined,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
