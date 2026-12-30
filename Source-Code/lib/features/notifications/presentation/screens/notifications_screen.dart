import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// In-app Notification Centre displaying booking requests, meeting approvals,
/// reminders, cancellations, and task deadline alerts with category filtering,
/// mark-as-read actions, swipe/button dismiss, and per-type preferences.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    required this.controller,
    this.onBack,
    this.onOpenRoute,
    super.key,
  });

  final NotificationsController controller;
  final VoidCallback? onBack;
  final ValueChanged<String>? onOpenRoute;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  bool _showPreferences = false;

  @override
  void initState() {
    super.initState();
    if (!widget.controller.isLoading) {
      widget.controller.loadNotifications();
    }
  }

  Future<void> _onTapNotification(AppNotification item) async {
    if (!item.isRead) {
      await widget.controller.markAsRead(item.id);
    }
    final route = item.targetRoute;
    if (route.isNotEmpty && widget.onOpenRoute != null && mounted) {
      widget.onOpenRoute!(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final body = ResponsiveContentContainer(
      maxWidth: 880,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          final items = controller.filteredNotifications;
          final unread = controller.unreadCount;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppSectionHeader(
                title: 'Notification Centre',
                subtitle: unread == 0
                    ? 'You are all caught up!'
                    : '$unread unread notification(s).',
                actionLabel: unread > 0 ? 'Mark all read' : null,
                onActionPressed: unread > 0 ? controller.markAllAsRead : null,
              ),
              const SizedBox(height: AppSpacing.sm),

              // --- Preferences toggle ---
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  FilterChip(
                    selected: _showPreferences,
                    avatar: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Notification Preferences'),
                    onSelected: (value) =>
                        setState(() => _showPreferences = value),
                  ),
                  FilterChip(
                    selected: controller.unreadOnly,
                    avatar: const Icon(Icons.mark_email_unread_outlined, size: 18),
                    label: Text('Unread ($unread)'),
                    onSelected: controller.setUnreadOnly,
                  ),
                ],
              ),

              if (_showPreferences) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                _PreferencesCard(
                  preferences: controller.preferences,
                  onChanged: controller.updatePreferences,
                ),
              ],
              const SizedBox(height: AppSpacing.md),

              // --- Category chips ---
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    ChoiceChip(
                      label: const Text('All'),
                      selected: controller.typeFilter == null,
                      onSelected: (_) => controller.setTypeFilter(null),
                    ),
                    for (final type in const <AppNotificationType>[
                      AppNotificationType.bookingRequest,
                      AppNotificationType.meetingApproved,
                      AppNotificationType.meetingReminder,
                      AppNotificationType.meetingCancelled,
                      AppNotificationType.taskDeadline,
                    ]) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      ChoiceChip(
                        label: Text(type.shortLabel),
                        selected: controller.typeFilter == type,
                        onSelected: (selected) =>
                            controller.setTypeFilter(selected ? type : null),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              // --- Feed list ---
              Expanded(
                child: AsyncStateView<List<AppNotification>>(
                  isLoading: controller.isLoading,
                  data: items,
                  errorMessage: controller.errorMessage,
                  isEmpty: items != null && items.isEmpty,
                  emptyIcon: Icons.notifications_none_rounded,
                  emptyTitle: controller.typeFilter != null ||
                          controller.unreadOnly
                      ? 'No matching notifications'
                      : 'No notifications yet',
                  emptyMessage: controller.typeFilter != null ||
                          controller.unreadOnly
                      ? 'Try clearing your filter to view earlier updates.'
                      : 'Booking requests, meeting approvals, reminders, cancellations, and task deadlines will appear here.',
                  onRetry: controller.typeFilter != null ||
                          controller.unreadOnly
                      ? controller.clearFilters
                      : controller.loadNotifications,
                  builder: (context, list) {
                    return RefreshIndicator(
                      onRefresh: controller.loadNotifications,
                      child: ListView.separated(
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, index) {
                          final item = list[index];
                          return Dismissible(
                            key: ValueKey<String>(item.id),
                            direction: DismissDirection.endToStart,
                            background: DecoratedBox(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.errorContainer,
                                borderRadius: AppRadius.lgBorder,
                              ),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    right: AppSpacing.xl,
                                  ),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    color: theme.colorScheme.onErrorContainer,
                                  ),
                                ),
                              ),
                            ),
                            onDismissed: (_) =>
                                controller.deleteNotification(item.id),
                            child: _NotificationTile(
                              notification: item,
                              onTap: () => _onTapNotification(item),
                              onMarkRead: item.isRead
                                  ? null
                                  : () => controller.markAsRead(item.id),
                              onDelete: () =>
                                  controller.deleteNotification(item.id),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );

    if (widget.onBack != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: widget.onBack,
          ),
        ),
        body: body,
      );
    }

    return body;
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
    required this.onDelete,
    this.onMarkRead,
  });

  final AppNotification notification;
  final VoidCallback onTap;
  final VoidCallback? onMarkRead;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (icon, tone, accent) = switch (notification.type) {
      AppNotificationType.bookingRequest => (
          Icons.calendar_today_rounded,
          AppStatusTone.warning,
          isDark ? AppColors.warningDark : AppColors.warning,
        ),
      AppNotificationType.meetingApproved => (
          Icons.event_available_rounded,
          AppStatusTone.success,
          isDark ? AppColors.successDark : AppColors.success,
        ),
      AppNotificationType.meetingReminder => (
          Icons.alarm_rounded,
          AppStatusTone.info,
          isDark ? AppColors.infoDark : AppColors.info,
        ),
      AppNotificationType.meetingCancelled => (
          Icons.event_busy_rounded,
          AppStatusTone.error,
          isDark ? AppColors.errorDark : AppColors.error,
        ),
      AppNotificationType.taskDeadline => (
          Icons.assignment_late_outlined,
          AppStatusTone.warning,
          isDark ? AppColors.secondaryLight : AppColors.secondary,
        ),
      AppNotificationType.general => (
          Icons.notifications_outlined,
          AppStatusTone.neutral,
          theme.colorScheme.primary,
        ),
    };

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: accent.withAlpha(isDark ? 48 : 26),
              borderRadius: AppRadius.mdBorder,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Icon(icon, color: accent, size: 24),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    AppStatusBadge(
                      label: notification.type.label,
                      tone: tone,
                      icon: icon,
                    ),
                    const Spacer(),
                    if (!notification.isRead)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const SizedBox(width: 10, height: 10),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  notification.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight:
                        notification.isRead ? FontWeight.w500 : FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notification.body,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        _relativeTime(notification.createdAt),
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                    if (onMarkRead != null)
                      TextButton(
                        onPressed: onMarkRead,
                        child: const Text('Mark read'),
                      ),
                    IconButton(
                      tooltip: 'Dismiss notification',
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: onDelete,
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

  static String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time.toLocal());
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

class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({
    required this.preferences,
    required this.onChanged,
  });

  final NotificationPreferences preferences;
  final ValueChanged<NotificationPreferences> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        children: <Widget>[
          SwitchListTile(
            title: const Text('Booking Requests'),
            subtitle: const Text('Alerts when a meeting request is submitted.'),
            value: preferences.bookingRequests,
            onChanged: (value) =>
                onChanged(preferences.copyWith(bookingRequests: value)),
          ),
          SwitchListTile(
            title: const Text('Meeting Approvals'),
            subtitle: const Text('Alerts when a mentor approves a meeting.'),
            value: preferences.meetingApprovals,
            onChanged: (value) =>
                onChanged(preferences.copyWith(meetingApprovals: value)),
          ),
          SwitchListTile(
            title: const Text('Meeting Reminders'),
            subtitle: const Text('Reminders ahead of upcoming sessions.'),
            value: preferences.meetingReminders,
            onChanged: (value) =>
                onChanged(preferences.copyWith(meetingReminders: value)),
          ),
          SwitchListTile(
            title: const Text('Cancellations'),
            subtitle: const Text('Alerts when a meeting is cancelled.'),
            value: preferences.cancellations,
            onChanged: (value) =>
                onChanged(preferences.copyWith(cancellations: value)),
          ),
          SwitchListTile(
            title: const Text('Task Deadlines'),
            subtitle: const Text('Alerts for upcoming and overdue follow-ups.'),
            value: preferences.taskDeadlines,
            onChanged: (value) =>
                onChanged(preferences.copyWith(taskDeadlines: value)),
          ),
        ],
      ),
    );
  }
}
