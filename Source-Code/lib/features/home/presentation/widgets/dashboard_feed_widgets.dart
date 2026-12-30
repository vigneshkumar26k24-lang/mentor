import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';

/// Accessible, large-target task row letting users check off pending tasks.
class TaskItemCard extends StatelessWidget {
  const TaskItemCard({
    required this.task,
    required this.onToggle,
    super.key,
  });

  final MentorshipTask task;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isHigh = task.priority == 'high';
    final isInProgress = task.status == TaskStatus.inProgress;

    return AppCard(
      onTap: onToggle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Checkbox(
            value: task.isCompleted,
            onChanged: (_) => onToggle(),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  task.title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    color: task.isCompleted
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                  ),
                ),
                if (task.description.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    task.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  'Due ${DateFormatter.shortDate(task.dueDate)}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
          if (isInProgress) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            const AppStatusBadge(
              label: 'In Progress',
              tone: AppStatusTone.info,
              icon: Icons.autorenew_rounded,
            ),
          ] else if (isHigh && !task.isCompleted) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            const AppStatusBadge(
              label: 'Priority',
              tone: AppStatusTone.warning,
              icon: Icons.priority_high_rounded,
            ),
          ],
        ],
      ),
    );
  }
}

/// Renders an item inside the Recent Activities feed with clear icon & time.
class ActivityFeedItem extends StatelessWidget {
  const ActivityFeedItem({
    required this.activity,
    super.key,
  });

  final ActivityItem activity;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (activity.type) {
      ActivityType.meeting => Icons.event_available_rounded,
      ActivityType.task => Icons.task_alt_rounded,
      ActivityType.mentor => Icons.groups_rounded,
      ActivityType.profile => Icons.person_outline_rounded,
    };

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: AppRadius.mdBorder,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Icon(
                icon,
                color: theme.colorScheme.primary,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(activity.title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  activity.description,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  _relativeTime(activity.timestamp),
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) {
      return 'Just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return '${diff.inDays}d ago';
    }
    return DateFormatter.shortDate(time);
  }
}
