import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/tasks/domain/usecases/save_task_usecase.dart';
import 'package:mentorio/shared/widgets/app_button.dart';

/// Opens a responsive modal sheet allowing mentors or users to create or edit
/// a follow-up task with description, deadline, priority, status, and optional
/// linked meeting.
Future<MentorshipTask?> showTaskEditorSheet(
  BuildContext context, {
  MentorshipTask? existingTask,
  String? initialSessionId,
  List<MentorshipSession> sessions = const <MentorshipSession>[],
  List<Mentor> mentors = const <Mentor>[],
  String defaultRole = 'user',
}) {
  return showModalBottomSheet<MentorshipTask>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _TaskEditorSheetBody(
      existingTask: existingTask,
      initialSessionId: initialSessionId,
      sessions: sessions,
      mentors: mentors,
      defaultRole: defaultRole,
    ),
  );
}

class _TaskEditorSheetBody extends StatefulWidget {
  const _TaskEditorSheetBody({
    required this.existingTask,
    required this.initialSessionId,
    required this.sessions,
    required this.mentors,
    required this.defaultRole,
  });

  final MentorshipTask? existingTask;
  final String? initialSessionId;
  final List<MentorshipSession> sessions;
  final List<Mentor> mentors;
  final String defaultRole;

  @override
  State<_TaskEditorSheetBody> createState() => _TaskEditorSheetBodyState();
}

class _TaskEditorSheetBodyState extends State<_TaskEditorSheetBody> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;

  late DateTime _dueDate;
  late String _priority;
  late TaskStatus _status;
  late String _createdByRole;
  String? _selectedSessionId;
  String? _selectedMentorId;

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController =
        TextEditingController(text: task?.description ?? '');
    final now = DateTime.now();
    _dueDate = task?.dueDate ?? DateTime(now.year, now.month, now.day + 3);
    _priority = task?.priority ?? 'normal';
    _status = task?.status ?? TaskStatus.pending;
    _createdByRole = task?.createdByRole ?? widget.defaultRole;

    final candidateSessionId = (task?.sessionId.isNotEmpty ?? false)
        ? task!.sessionId
        : widget.initialSessionId;
    if (candidateSessionId != null &&
        widget.sessions.any((s) => s.id == candidateSessionId)) {
      _selectedSessionId = candidateSessionId;
    }

    if (task != null &&
        task.mentorId.isNotEmpty &&
        widget.mentors.any((m) => m.id == task.mentorId)) {
      _selectedMentorId = task.mentorId;
    } else if (_selectedSessionId != null) {
      for (final session in widget.sessions) {
        if (session.id == _selectedSessionId && session.mentorId.isNotEmpty) {
          _selectedMentorId = session.mentorId;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final earliest = DateTime(now.year - 1, now.month, now.day);
    final latest = DateTime(now.year + 2, now.month, now.day);
    final initial = _dueDate.isBefore(earliest)
        ? earliest
        : (_dueDate.isAfter(latest) ? latest : _dueDate);

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: earliest,
      lastDate: latest,
      helpText: 'Select task deadline',
    );
    if (picked != null && mounted) {
      setState(() {
        _dueDate = picked;
      });
    }
  }

  void _submit() {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) {
      return;
    }

    MentorshipSession? linkedSession;
    if (_selectedSessionId != null) {
      for (final session in widget.sessions) {
        if (session.id == _selectedSessionId) {
          linkedSession = session;
          break;
        }
      }
    }

    Mentor? linkedMentor;
    if (_selectedMentorId != null) {
      for (final mentor in widget.mentors) {
        if (mentor.id == _selectedMentorId) {
          linkedMentor = mentor;
          break;
        }
      }
    }

    final createdByName = _createdByRole == 'mentor'
        ? (linkedMentor?.name ??
            linkedSession?.mentorName ??
            widget.existingTask?.createdByName ??
            'Mentor')
        : '';

    final result = MentorshipTask(
      id: widget.existingTask?.id ?? '',
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      dueDate: _dueDate,
      priority: _priority,
      status: _status,
      sessionId: linkedSession?.id ?? widget.existingTask?.sessionId ?? '',
      sessionTopic:
          linkedSession?.topic ?? widget.existingTask?.sessionTopic ?? '',
      mentorId: linkedMentor?.id ??
          linkedSession?.mentorId ??
          widget.existingTask?.mentorId ??
          '',
      createdByRole: _createdByRole,
      createdByName: createdByName,
      updatedAt: DateTime.now().toUtc(),
    );

    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                _isEditing ? 'Edit Action Item' : 'New Action Item',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Track follow-up work with clear deadlines, priority, and status.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.lg),

              TextFormField(
                controller: _titleController,
                textCapitalization: TextCapitalization.sentences,
                maxLength: SaveTaskUseCase.maxTitleLength,
                decoration: const InputDecoration(
                  labelText: 'Task title',
                  hintText: 'e.g., Implement unit tests for booking flow',
                  prefixIcon: Icon(Icons.task_alt_rounded),
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.length < SaveTaskUseCase.minTitleLength) {
                    return 'Enter at least ${SaveTaskUseCase.minTitleLength} characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                minLines: 2,
                maxLines: 4,
                maxLength: SaveTaskUseCase.maxDescriptionLength,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Add concrete steps, links, or expectations.',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                children: <Widget>[
                  Icon(
                    Icons.event_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Deadline', style: theme.textTheme.labelSmall),
                        Text(
                          DateFormatter.shortDate(_dueDate),
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                  AppButton(
                    label: 'Pick Date',
                    icon: Icons.edit_calendar_rounded,
                    variant: AppButtonVariant.outlined,
                    onPressed: _pickDeadline,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              Text('Priority', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: TaskPriority.values.map((item) {
                  return ChoiceChip(
                    label: Text(item.label),
                    selected: _priority == item.name,
                    onSelected: (_) => setState(() => _priority = item.name),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),

              Text('Status', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: TaskStatus.values.map((item) {
                  return ChoiceChip(
                    label: Text(item.label),
                    selected: _status == item,
                    onSelected: (_) => setState(() => _status = item),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.lg),

              Text('Created By', style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  ChoiceChip(
                    label: const Text('Personal (User)'),
                    selected: _createdByRole == 'user',
                    onSelected: (_) =>
                        setState(() => _createdByRole = 'user'),
                  ),
                  ChoiceChip(
                    label: const Text('Assigned by Mentor'),
                    selected: _createdByRole == 'mentor',
                    onSelected: (_) =>
                        setState(() => _createdByRole = 'mentor'),
                  ),
                ],
              ),

              if (widget.mentors.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String?>(
                  key: ValueKey<String?>('mentor-$_selectedMentorId'),
                  initialValue: _selectedMentorId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Mentor (optional)',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...widget.mentors.map(
                      (mentor) => DropdownMenuItem<String?>(
                        value: mentor.id,
                        child: Text(
                          mentor.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedMentorId = value),
                ),
              ],

              if (widget.sessions.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String?>(
                  key: ValueKey<String?>('session-$_selectedSessionId'),
                  initialValue: _selectedSessionId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Related meeting (optional)',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  items: <DropdownMenuItem<String?>>[
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...widget.sessions.map(
                      (session) => DropdownMenuItem<String?>(
                        value: session.id,
                        child: Text(
                          '${session.topic} (${session.mentorName})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) =>
                      setState(() => _selectedSessionId = value),
                ),
              ],

              const SizedBox(height: AppSpacing.xl),
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: <Widget>[
                  AppButton(
                    label: _isEditing ? 'Save Changes' : 'Create Task',
                    icon: _isEditing ? Icons.save_outlined : Icons.add_rounded,
                    variant: AppButtonVariant.primary,
                    isLarge: true,
                    onPressed: _submit,
                  ),
                  AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.outlined,
                    isLarge: true,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
