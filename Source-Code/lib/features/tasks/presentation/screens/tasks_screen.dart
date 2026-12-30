import 'package:flutter/material.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:mentorio/features/tasks/presentation/widgets/task_editor_sheet.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Full task & action-item workspace letting users and mentors create, edit,
/// delete, filter, and track follow-up tasks across Pending, In Progress, and
/// Completed states.
class TasksScreen extends StatefulWidget {
  const TasksScreen({
    required this.tasksController,
    this.sessionsController,
    this.mentorsController,
    this.initialSessionId,
    this.onBack,
    this.onTasksChanged,
    super.key,
  });

  final TasksController tasksController;
  final SessionsController? sessionsController;
  final MentorsController? mentorsController;
  final String? initialSessionId;
  final VoidCallback? onBack;
  final VoidCallback? onTasksChanged;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initialize();
    });
  }

  @override
  void didUpdateWidget(covariant TasksScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSessionId != widget.initialSessionId) {
      widget.tasksController.setSessionFilter(widget.initialSessionId);
    }
  }

  Future<void> _initialize() async {
    if (!mounted) {
      return;
    }
    widget.tasksController.setSessionFilter(widget.initialSessionId);
    if (!widget.tasksController.isLoading) {
      await widget.tasksController.loadTasks();
    }
    final sessions = widget.sessionsController;
    if (sessions != null && sessions.sessions == null && !sessions.isLoading) {
      await sessions.loadSessions();
    }
    final mentors = widget.mentorsController;
    if (mentors != null && mentors.mentors == null && !mentors.isLoading) {
      await mentors.loadMentors();
    }
  }

  Future<void> _openEditor({MentorshipTask? existingTask}) async {
    final sessions =
        widget.sessionsController?.sessions ?? const <MentorshipSession>[];
    final mentors = widget.mentorsController?.mentors ?? const <Mentor>[];

    final draft = await showTaskEditorSheet(
      context,
      existingTask: existingTask,
      initialSessionId: widget.tasksController.sessionFilter,
      sessions: sessions,
      mentors: mentors,
    );

    if (draft == null || !mounted) {
      return;
    }

    final saved = await widget.tasksController.saveTask(draft);
    if (!mounted) {
      return;
    }

    if (saved != null) {
      widget.onTasksChanged?.call();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existingTask != null
                ? 'Task "${saved.title}" updated.'
                : 'Task "${saved.title}" created.',
          ),
        ),
      );
    } else if (widget.tasksController.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.tasksController.errorMessage!)),
      );
    }
  }

  Future<void> _changeStatus(MentorshipTask task, TaskStatus status) async {
    if (task.status == status) {
      return;
    }
    final result = await widget.tasksController.updateTaskStatus(
      task.id,
      status,
    );
    if (!mounted) {
      return;
    }
    switch (result) {
      case Success<MentorshipTask>():
        widget.onTasksChanged?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('"${task.title}" moved to ${status.label}.'),
          ),
        );
      case ErrorResult<MentorshipTask>(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  Future<void> _confirmDelete(MentorshipTask task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Remove "${task.title}" from your action items?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep Task'),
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

    final result = await widget.tasksController.deleteTask(task.id);
    if (!mounted) {
      return;
    }
    switch (result) {
      case Success<void>():
        widget.onTasksChanged?.call();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Task "${task.title}" deleted.')),
        );
      case ErrorResult<void>(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = ResponsiveContentContainer(
      maxWidth: 920,
      child: ListenableBuilder(
        listenable: widget.tasksController,
        builder: (context, _) {
          final controller = widget.tasksController;
          final tasks = controller.filteredTasks;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const AppSectionHeader(
                title: 'Action Items & Tasks',
                subtitle:
                    'Track mentorship follow-ups across pending, in-progress, and completed stages.',
              ),
              const SizedBox(height: AppSpacing.md),
              _TaskProgressSummary(controller: controller),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  AppButton(
                    label: 'New Action Item',
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.primary,
                    onPressed: _openEditor,
                  ),
                  if (controller.sessionFilter != null)
                    InputChip(
                      label: const Text('Filtered by meeting'),
                      onDeleted: () => controller.setSessionFilter(null),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    ChoiceChip(
                      label: Text('All (${controller.totalCount})'),
                      selected: controller.statusFilter == null,
                      onSelected: (_) => controller.setStatusFilter(null),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: Text('Pending (${controller.pendingCount})'),
                      selected: controller.statusFilter == TaskStatus.pending,
                      onSelected: (_) =>
                          controller.setStatusFilter(TaskStatus.pending),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label:
                          Text('In Progress (${controller.inProgressCount})'),
                      selected:
                          controller.statusFilter == TaskStatus.inProgress,
                      onSelected: (_) =>
                          controller.setStatusFilter(TaskStatus.inProgress),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: Text('Completed (${controller.completedCount})'),
                      selected: controller.statusFilter == TaskStatus.completed,
                      onSelected: (_) =>
                          controller.setStatusFilter(TaskStatus.completed),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    ChoiceChip(
                      label: const Text('All Priorities'),
                      selected: controller.priorityFilter == null,
                      onSelected: (_) => controller.setPriorityFilter(null),
                    ),
                    for (final priority in TaskPriority.values) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      ChoiceChip(
                        label: Text(priority.label),
                        selected: controller.priorityFilter == priority.name,
                        onSelected: (selected) => controller.setPriorityFilter(
                          selected ? priority.name : null,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: AsyncStateView<List<MentorshipTask>>(
                  isLoading: controller.isLoading,
                  data: tasks,
                  errorMessage: controller.errorMessage,
                  isEmpty: tasks != null && tasks.isEmpty,
                  emptyIcon: Icons.checklist_rounded,
                  emptyTitle: 'No tasks match your filters',
                  emptyMessage:
                      'Create a new action item or clear your active filters to see all tasks.',
                  onRetry: () {
                    if (controller.errorMessage != null) {
                      controller.loadTasks();
                    } else {
                      controller.clearFilters();
                    }
                  },
                  builder: (context, items) {
                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final task = items[index];
                        return _ActionItemCard(
                          task: task,
                          onStatusChanged: (status) =>
                              _changeStatus(task, status),
                          onEdit: () => _openEditor(existingTask: task),
                          onDelete: () => _confirmDelete(task),
                        );
                      },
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
          title: const Text('Action Items'),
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

class _TaskProgressSummary extends StatelessWidget {
  const _TaskProgressSummary({required this.controller});

  final TasksController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pct = (controller.completionRate * 100).round();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Progress Summary',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                '$pct% complete',
                style: theme.textTheme.titleSmall?.copyWith(
                  color: isDark ? AppColors.successDark : AppColors.success,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: AppRadius.fullBorder,
            child: LinearProgressIndicator(
              value: controller.completionRate,
              minHeight: 10,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              AppStatusBadge(
                label: '${controller.pendingCount} Pending',
                tone: AppStatusTone.warning,
                icon: Icons.hourglass_top_rounded,
              ),
              AppStatusBadge(
                label: '${controller.inProgressCount} In Progress',
                tone: AppStatusTone.info,
                icon: Icons.autorenew_rounded,
              ),
              AppStatusBadge(
                label: '${controller.completedCount} Completed',
                tone: AppStatusTone.success,
                icon: Icons.check_circle_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionItemCard extends StatelessWidget {
  const _ActionItemCard({
    required this.task,
    required this.onStatusChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final MentorshipTask task;
  final ValueChanged<TaskStatus> onStatusChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);
    final overdue = task.isOverdue();

    final (statusTone, statusIcon) = switch (task.status) {
      TaskStatus.pending => (AppStatusTone.warning, Icons.hourglass_top_rounded),
      TaskStatus.inProgress => (AppStatusTone.info, Icons.autorenew_rounded),
      TaskStatus.completed => (AppStatusTone.success, Icons.check_circle_rounded),
    };

    final priorityTone = switch (task.taskPriority) {
      TaskPriority.high => AppStatusTone.error,
      TaskPriority.normal => AppStatusTone.neutral,
      TaskPriority.low => AppStatusTone.success,
    };

    return AppCard(
      onTap: onEdit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      children: <Widget>[
                        AppStatusBadge(
                          label: task.status.label,
                          tone: statusTone,
                          icon: statusIcon,
                        ),
                        AppStatusBadge(
                          label: '${task.taskPriority.label} Priority',
                          tone: priorityTone,
                          icon: Icons.flag_outlined,
                        ),
                        if (overdue)
                          const AppStatusBadge(
                            label: 'Overdue',
                            tone: AppStatusTone.error,
                            icon: Icons.warning_amber_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      task.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        decoration: task.status == TaskStatus.completed
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit task',
                icon: const Icon(Icons.edit_outlined),
                onPressed: onEdit,
              ),
              IconButton(
                tooltip: 'Delete task',
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: onDelete,
              ),
            ],
          ),
          if (task.description.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(task.description, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    Icons.event_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Due ${DateFormatter.shortDate(task.dueDate)}',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    task.isAssignedByMentor
                        ? Icons.verified_user_outlined
                        : Icons.person_outline_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    task.isAssignedByMentor
                        ? 'Mentor${task.createdByName.isNotEmpty ? ' • ${task.createdByName}' : ''}'
                        : 'Personal task',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
              if (task.sessionTopic.isNotEmpty)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      task.sessionTopic,
                      style: theme.textTheme.labelSmall,
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          if (isMobile)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Update status:', style: theme.textTheme.labelSmall),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: TaskStatus.values.map((status) {
                    return ChoiceChip(
                      label: Text(status.label),
                      selected: task.status == status,
                      onSelected: (_) => onStatusChanged(status),
                    );
                  }).toList(),
                ),
              ],
            )
          else
            Row(
              children: <Widget>[
                Text('Status:', style: theme.textTheme.labelSmall),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: TaskStatus.values.map((status) {
                      return ChoiceChip(
                        label: Text(status.label),
                        selected: task.status == status,
                        onSelected: (_) => onStatusChanged(status),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
