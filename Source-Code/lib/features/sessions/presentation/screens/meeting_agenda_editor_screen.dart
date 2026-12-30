import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/domain/usecases/save_agenda_usecase.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Form screen for creating or editing a mentorship meeting agenda containing
/// discussion topics, goals, questions, and optional prep notes.
class MeetingAgendaEditorScreen extends StatefulWidget {
  const MeetingAgendaEditorScreen({
    required this.sessionId,
    required this.ownerId,
    required this.agendaController,
    required this.sessionsController,
    required this.onCancel,
    required this.onSaved,
    super.key,
  });

  final String sessionId;
  final String ownerId;
  final AgendaController agendaController;
  final SessionsController sessionsController;
  final VoidCallback onCancel;
  final ValueChanged<MeetingAgenda> onSaved;

  @override
  State<MeetingAgendaEditorScreen> createState() =>
      _MeetingAgendaEditorScreenState();
}

class _MeetingAgendaEditorScreenState extends State<MeetingAgendaEditorScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _topicInputController = TextEditingController();
  final TextEditingController _goalInputController = TextEditingController();
  final TextEditingController _questionInputController =
      TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  final List<String> _topics = <String>[];
  final List<String> _goals = <String>[];
  final List<String> _questions = <String>[];

  DateTime? _existingCreatedAt;
  bool _isBootstrapping = true;
  bool _isEditingExisting = false;
  String? _localValidationError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _bootstrap();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _topicInputController.dispose();
    _goalInputController.dispose();
    _questionInputController.dispose();
    _notesController.dispose();
    super.dispose();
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

  Future<void> _bootstrap() async {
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

    final existing =
        await widget.agendaController.loadAgendaForSession(widget.sessionId);
    if (!mounted) {
      return;
    }

    final session = _findSession();
    setState(() {
      if (existing != null) {
        _isEditingExisting = true;
        _existingCreatedAt = existing.createdAt;
        _titleController.text = existing.title;
        _notesController.text = existing.notes;
        _topics
          ..clear()
          ..addAll(existing.discussionTopics);
        _goals
          ..clear()
          ..addAll(existing.goals);
        _questions
          ..clear()
          ..addAll(existing.questions);
      } else {
        _isEditingExisting = false;
        _titleController.text = session?.topic ?? 'Meeting Agenda';
      }
      _isBootstrapping = false;
    });
  }

  void _addItem(
    TextEditingController inputController,
    List<String> target,
    String sectionLabel,
  ) {
    final value = inputController.text.trim();
    if (value.isEmpty) {
      return;
    }
    if (target.length >= SaveAgendaUseCase.maxItemsPerSection) {
      setState(() {
        _localValidationError =
            '$sectionLabel can have up to ${SaveAgendaUseCase.maxItemsPerSection} items.';
      });
      return;
    }
    if (value.length > SaveAgendaUseCase.maxItemLength) {
      setState(() {
        _localValidationError =
            'Each item must be ${SaveAgendaUseCase.maxItemLength} characters or fewer.';
      });
      return;
    }
    setState(() {
      target.add(value);
      inputController.clear();
      _localValidationError = null;
    });
    widget.agendaController.clearError();
  }

  Future<void> _editItem(
    List<String> target,
    int index,
    String label,
  ) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditAgendaItemDialog(
        label: label,
        initialValue: target[index],
      ),
    );

    if (updated != null && updated.isNotEmpty && mounted) {
      setState(() {
        target[index] = updated;
        _localValidationError = null;
      });
    }
  }

  void _removeItem(List<String> target, int index) {
    setState(() {
      target.removeAt(index);
    });
  }

  void _commitPendingInputs() {
    if (_topicInputController.text.trim().isNotEmpty) {
      _addItem(_topicInputController, _topics, 'Discussion topics');
    }
    if (_goalInputController.text.trim().isNotEmpty) {
      _addItem(_goalInputController, _goals, 'Goals');
    }
    if (_questionInputController.text.trim().isNotEmpty) {
      _addItem(_questionInputController, _questions, 'Questions');
    }
  }

  Future<void> _save() async {
    _commitPendingInputs();
    if (_topics.isEmpty && _goals.isEmpty && _questions.isEmpty) {
      setState(() {
        _localValidationError =
            'Add at least one discussion topic, goal, or question before saving.';
      });
      return;
    }

    final session = _findSession();
    final now = DateTime.now().toUtc();
    final agenda = MeetingAgenda(
      id: widget.sessionId,
      sessionId: widget.sessionId,
      ownerId: widget.ownerId,
      mentorId: session?.mentorId ?? '',
      mentorName: session?.mentorName ?? '',
      title: _titleController.text.trim(),
      meetingDate: session?.scheduledAt,
      discussionTopics: List<String>.unmodifiable(_topics),
      goals: List<String>.unmodifiable(_goals),
      questions: List<String>.unmodifiable(_questions),
      notes: _notesController.text.trim(),
      createdAt: _existingCreatedAt ?? now,
      updatedAt: now,
    );

    final saved = await widget.agendaController.saveAgenda(agenda);
    if (!mounted || saved == null) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditingExisting
              ? 'Meeting agenda updated.'
              : 'Meeting agenda saved.',
        ),
      ),
    );
    widget.onSaved(saved);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditingExisting ? 'Edit Meeting Agenda' : 'Create Meeting Agenda',
        ),
        leading: IconButton(
          tooltip: 'Cancel',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onCancel,
        ),
      ),
      body: ResponsiveContentContainer(
        maxWidth: 820,
        child: _isBootstrapping
            ? const Center(child: CircularProgressIndicator())
            : ListenableBuilder(
                listenable: widget.agendaController,
                builder: (context, _) {
                  final controller = widget.agendaController;
                  final errorText =
                      _localValidationError ?? controller.errorMessage;
                  final isDark = theme.brightness == Brightness.dark;

                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const AppSectionHeader(
                          title: 'Agenda Title',
                          subtitle:
                              'Give your meeting preparation a clear, recognizable title.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppCard(
                          child: TextField(
                            controller: _titleController,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Agenda title',
                              prefixIcon: Icon(Icons.title_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        _AgendaSectionEditor(
                          title: 'Discussion Topics',
                          subtitle:
                              'List the main subjects you want to cover.',
                          fieldLabel: 'Add a discussion topic',
                          addButtonLabel: 'Add Topic',
                          itemLabel: 'Topic',
                          icon: Icons.forum_outlined,
                          accentColor: theme.colorScheme.primary,
                          controller: _topicInputController,
                          items: _topics,
                          onAdd: () => _addItem(
                            _topicInputController,
                            _topics,
                            'Discussion topics',
                          ),
                          onEdit: (index) =>
                              _editItem(_topics, index, 'Topic'),
                          onRemove: (index) => _removeItem(_topics, index),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        _AgendaSectionEditor(
                          title: 'Goals',
                          subtitle:
                              'Define what a successful meeting looks like.',
                          fieldLabel: 'Add a meeting goal',
                          addButtonLabel: 'Add Goal',
                          itemLabel: 'Goal',
                          icon: Icons.flag_outlined,
                          accentColor:
                              isDark ? AppColors.successDark : AppColors.success,
                          controller: _goalInputController,
                          items: _goals,
                          onAdd: () => _addItem(
                            _goalInputController,
                            _goals,
                            'Goals',
                          ),
                          onEdit: (index) => _editItem(_goals, index, 'Goal'),
                          onRemove: (index) => _removeItem(_goals, index),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        _AgendaSectionEditor(
                          title: 'Questions',
                          subtitle:
                              'Write specific questions you want to ask your mentor.',
                          fieldLabel: 'Add a question',
                          addButtonLabel: 'Add Question',
                          itemLabel: 'Question',
                          icon: Icons.help_outline_rounded,
                          accentColor: isDark
                              ? AppColors.secondaryLight
                              : AppColors.secondary,
                          controller: _questionInputController,
                          items: _questions,
                          onAdd: () => _addItem(
                            _questionInputController,
                            _questions,
                            'Questions',
                          ),
                          onEdit: (index) =>
                              _editItem(_questions, index, 'Question'),
                          onRemove: (index) => _removeItem(_questions, index),
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        const AppSectionHeader(
                          title: 'Additional Notes',
                          subtitle:
                              'Optional context, links, or prep reminders.',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        AppCard(
                          child: TextField(
                            controller: _notesController,
                            minLines: 3,
                            maxLines: 6,
                            maxLength: SaveAgendaUseCase.maxNotesLength,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: const InputDecoration(
                              labelText: 'Notes (optional)',
                              hintText:
                                  'Add links, milestones, or background context for your mentor.',
                              alignLabelWithHint: true,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        if (errorText != null) ...<Widget>[
                          _AgendaErrorBanner(message: errorText),
                          const SizedBox(height: AppSpacing.lg),
                        ],

                        Wrap(
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.md,
                          children: <Widget>[
                            SizedBox(
                              width: isMobile ? double.infinity : null,
                              child: AppButton(
                                label: 'Save Agenda',
                                icon: Icons.save_outlined,
                                variant: AppButtonVariant.primary,
                                isLarge: true,
                                isLoading: controller.isSaving,
                                onPressed: controller.isSaving ? null : _save,
                              ),
                            ),
                            SizedBox(
                              width: isMobile ? double.infinity : null,
                              child: AppButton(
                                label: 'Cancel',
                                variant: AppButtonVariant.outlined,
                                isLarge: true,
                                onPressed:
                                    controller.isSaving ? null : widget.onCancel,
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

class _AgendaSectionEditor extends StatelessWidget {
  const _AgendaSectionEditor({
    required this.title,
    required this.subtitle,
    required this.fieldLabel,
    required this.addButtonLabel,
    required this.itemLabel,
    required this.icon,
    required this.accentColor,
    required this.controller,
    required this.items,
    required this.onAdd,
    required this.onEdit,
    required this.onRemove,
  });

  final String title;
  final String subtitle;
  final String fieldLabel;
  final String addButtonLabel;
  final String itemLabel;
  final IconData icon;
  final Color accentColor;
  final TextEditingController controller;
  final List<String> items;
  final VoidCallback onAdd;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMobile = Responsive.isMobile(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppSectionHeader(title: title, subtitle: subtitle),
        const SizedBox(height: AppSpacing.md),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (isMobile) ...<Widget>[
                TextField(
                  controller: controller,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: fieldLabel,
                    prefixIcon: Icon(icon),
                  ),
                  onSubmitted: (_) => onAdd(),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: addButtonLabel,
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.tonal,
                  isExpanded: true,
                  onPressed: onAdd,
                ),
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: TextField(
                        controller: controller,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: fieldLabel,
                          prefixIcon: Icon(icon),
                        ),
                        onSubmitted: (_) => onAdd(),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    AppButton(
                      label: addButtonLabel,
                      icon: Icons.add_rounded,
                      variant: AppButtonVariant.tonal,
                      onPressed: onAdd,
                    ),
                  ],
                ),
              const SizedBox(height: AppSpacing.md),
              if (items.isEmpty)
                Text(
                  'No ${title.toLowerCase()} added yet.',
                  style: theme.textTheme.bodySmall,
                )
              else
                Column(
                  children: <Widget>[
                    for (var i = 0; i < items.length; i++) ...<Widget>[
                      Row(
                        children: <Widget>[
                          Icon(icon, size: 20, color: accentColor),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              items[i],
                              style: theme.textTheme.bodyLarge,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit $itemLabel ${i + 1}',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => onEdit(i),
                          ),
                          IconButton(
                            tooltip: 'Remove $itemLabel ${i + 1}',
                            icon: const Icon(Icons.delete_outline_rounded),
                            onPressed: () => onRemove(i),
                          ),
                        ],
                      ),
                      if (i < items.length - 1) const Divider(),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EditAgendaItemDialog extends StatefulWidget {
  const _EditAgendaItemDialog({
    required this.label,
    required this.initialValue,
  });

  final String label;
  final String initialValue;

  @override
  State<_EditAgendaItemDialog> createState() => _EditAgendaItemDialogState();
}

class _EditAgendaItemDialogState extends State<_EditAgendaItemDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Edit ${widget.label}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: SaveAgendaUseCase.maxItemLength,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(labelText: widget.label),
        onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text.trim()),
          child: const Text('Update'),
        ),
      ],
    );
  }
}

class _AgendaErrorBanner extends StatelessWidget {
  const _AgendaErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final errorColor = isDark ? AppColors.errorDark : AppColors.error;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: errorColor.withAlpha(isDark ? 42 : 24),
        borderRadius: AppRadius.mdBorder,
        border: Border.all(color: errorColor.withAlpha(isDark ? 140 : 96)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            Icon(Icons.error_outline_rounded, color: errorColor),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
