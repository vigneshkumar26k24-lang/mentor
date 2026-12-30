import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin mentor management screen supporting add, edit, approve, and
/// deactivate actions across mentor profiles, expertise, availability, and bio.
class AdminMentorsScreen extends StatefulWidget {
  const AdminMentorsScreen({
    required this.controller,
    this.adminController,
    super.key,
  });

  final MentorsController controller;
  final AdminController? adminController;

  @override
  State<AdminMentorsScreen> createState() => _AdminMentorsScreenState();
}

class _AdminMentorsScreenState extends State<AdminMentorsScreen> {
  final Map<String, Mentor> _localOverrides = <String, Mentor>{};
  final List<Mentor> _addedMentors = <Mentor>[];

  @override
  void initState() {
    super.initState();
    if (widget.controller.mentors == null && !widget.controller.isLoading) {
      widget.controller.loadMentors();
    }
  }

  List<Mentor> _mergedMentors(List<Mentor> base) {
    final result = base.map((m) => _localOverrides[m.id] ?? m).toList();
    for (final added in _addedMentors) {
      if (!result.any((m) => m.id == added.id)) {
        result.insert(0, _localOverrides[added.id] ?? added);
      }
    }
    return result;
  }

  Future<void> _openMentorEditor({Mentor? existing}) async {
    final saved = await showModalBottomSheet<Mentor>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _MentorEditorSheet(existing: existing),
    );
    if (saved == null || !mounted) {
      return;
    }

    await widget.adminController?.saveMentor(saved);
    if (!mounted) {
      return;
    }

    setState(() {
      if (existing == null) {
        _addedMentors.insert(0, saved);
      } else {
        _localOverrides[saved.id] = saved;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existing == null
              ? 'Mentor "${saved.name}" added.'
              : 'Mentor "${saved.name}" updated.',
        ),
      ),
    );
  }

  Future<void> _toggleApproval(Mentor mentor) async {
    final nextAvailable = !mentor.isAvailable;
    await widget.adminController?.setMentorAvailability(
      mentor.id,
      nextAvailable,
    );
    if (!mounted) {
      return;
    }

    setState(() {
      _localOverrides[mentor.id] = Mentor(
        id: mentor.id,
        name: mentor.name,
        role: mentor.role,
        company: mentor.company,
        skills: mentor.skills,
        rating: mentor.rating,
        sessionsCompleted: mentor.sessionsCompleted,
        isAvailable: nextAvailable,
        bio: mentor.bio,
        experienceYears: mentor.experienceYears,
        photoUrl: mentor.photoUrl,
        availabilitySlots: mentor.availabilitySlots,
        email: mentor.email,
        phone: mentor.phone,
        linkedinUrl: mentor.linkedinUrl,
        location: mentor.location,
        languages: mentor.languages,
      );
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nextAvailable
              ? '${mentor.name} approved and activated.'
              : '${mentor.name} deactivated.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ResponsiveContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppSectionHeader(
            title: 'Mentor Administration',
            subtitle:
                'Add, edit, approve, and manage mentor profiles and availability.',
            actionLabel: 'Add Mentor',
            onActionPressed: _openMentorEditor,
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                final mentors = widget.controller.mentors;
                final merged =
                    mentors != null ? _mergedMentors(mentors) : null;
                return AsyncStateView<List<Mentor>>(
                  isLoading: widget.controller.isLoading,
                  data: merged,
                  errorMessage: widget.controller.errorMessage,
                  isEmpty: merged != null && merged.isEmpty,
                  emptyIcon: Icons.workspace_premium_outlined,
                  emptyTitle: 'No mentor records yet',
                  emptyMessage: 'Add a mentor profile to get started.',
                  onRetry: () => widget.controller.loadMentors(query: ''),
                  builder: (context, items) {
                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final mentor = items[index];
                        return AppCard(
                          child: SizedBox(
                            width: double.infinity,
                            child: Wrap(
                              spacing: AppSpacing.md,
                              runSpacing: AppSpacing.md,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: <Widget>[
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    AppAvatar(name: mentor.name, radius: 26),
                                    const SizedBox(width: AppSpacing.md),
                                    Flexible(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            mentor.name,
                                            style: textTheme.titleMedium,
                                          ),
                                          Text(
                                            '${mentor.role} • ${mentor.company}',
                                            style: textTheme.bodyMedium,
                                          ),
                                          const SizedBox(height: AppSpacing.xs),
                                          Wrap(
                                            spacing: AppSpacing.xs,
                                            runSpacing: AppSpacing.xs,
                                            children: <Widget>[
                                              AppStatusBadge(
                                                label: mentor.isAvailable
                                                    ? 'Approved'
                                                    : 'Inactive',
                                                tone: mentor.isAvailable
                                                    ? AppStatusTone.success
                                                    : AppStatusTone.warning,
                                              ),
                                              if (mentor.experienceYears > 0)
                                                AppStatusBadge(
                                                  label:
                                                      '${mentor.experienceYears} yrs',
                                                  tone: AppStatusTone.neutral,
                                                  icon: Icons
                                                      .work_history_outlined,
                                                ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs,
                                  children: <Widget>[
                                    AppButton(
                                      label: 'Edit',
                                      icon: Icons.edit_outlined,
                                      variant: AppButtonVariant.outlined,
                                      onPressed: () =>
                                          _openMentorEditor(existing: mentor),
                                    ),
                                    AppButton(
                                      label: mentor.isAvailable
                                          ? 'Deactivate'
                                          : 'Approve',
                                      icon: mentor.isAvailable
                                          ? Icons.block_rounded
                                          : Icons.check_circle_outline_rounded,
                                      variant: mentor.isAvailable
                                          ? AppButtonVariant.tonal
                                          : AppButtonVariant.primary,
                                      onPressed: () => _toggleApproval(mentor),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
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

class _MentorEditorSheet extends StatefulWidget {
  const _MentorEditorSheet({this.existing});

  final Mentor? existing;

  @override
  State<_MentorEditorSheet> createState() => _MentorEditorSheetState();
}

class _MentorEditorSheetState extends State<_MentorEditorSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _roleController;
  late final TextEditingController _companyController;
  late final TextEditingController _skillsController;
  late final TextEditingController _experienceController;
  late final TextEditingController _availabilityController;
  late final TextEditingController _emailController;
  late final TextEditingController _bioController;
  late bool _isAvailable;

  @override
  void initState() {
    super.initState();
    final m = widget.existing;
    _nameController = TextEditingController(text: m?.name ?? '');
    _roleController = TextEditingController(text: m?.role ?? '');
    _companyController = TextEditingController(text: m?.company ?? '');
    _skillsController =
        TextEditingController(text: m?.skills.join(', ') ?? '');
    _experienceController =
        TextEditingController(text: (m?.experienceYears ?? 5).toString());
    _availabilityController = TextEditingController(
      text: m?.availabilitySlots.join('\n') ?? '',
    );
    _emailController = TextEditingController(text: m?.email ?? '');
    _bioController = TextEditingController(text: m?.bio ?? '');
    _isAvailable = m?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _companyController.dispose();
    _skillsController.dispose();
    _experienceController.dispose();
    _availabilityController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final existing = widget.existing;
    final skills = _skillsController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final availability = _availabilityController.text
        .split('\n')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final mentor = Mentor(
      id: existing?.id ?? 'm-${DateTime.now().millisecondsSinceEpoch}',
      name: _nameController.text.trim(),
      role: _roleController.text.trim(),
      company: _companyController.text.trim(),
      skills: skills.isEmpty ? const <String>['Mentorship'] : skills,
      rating: existing?.rating ?? 5.0,
      sessionsCompleted: existing?.sessionsCompleted ?? 0,
      isAvailable: _isAvailable,
      experienceYears: int.tryParse(_experienceController.text.trim()) ?? 0,
      availabilitySlots: availability,
      email: _emailController.text.trim(),
      bio: _bioController.text.trim(),
      location: existing?.location ?? '',
      phone: existing?.phone ?? '',
      linkedinUrl: existing?.linkedinUrl ?? '',
      languages: existing?.languages ?? const <String>['English'],
      photoUrl: existing?.photoUrl ?? '',
    );
    Navigator.of(context).pop(mentor);
  }

  @override
  Widget build(BuildContext context) {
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
                widget.existing == null ? 'Add Mentor' : 'Edit Mentor',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _roleController,
                decoration: const InputDecoration(labelText: 'Role / Title'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _companyController,
                decoration: const InputDecoration(labelText: 'Company'),
                validator: (v) =>
                    (v?.trim().isEmpty ?? true) ? 'Required' : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _experienceController,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Years of experience'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _skillsController,
                decoration: const InputDecoration(
                  labelText: 'Expertise (comma-separated)',
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _availabilityController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Availability slots (one per line)',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _bioController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Bio',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Approved & Available'),
                value: _isAvailable,
                onChanged: (value) => setState(() => _isAvailable = value),
              ),
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.md,
                children: <Widget>[
                  AppButton(
                    label: widget.existing == null
                        ? 'Add Mentor'
                        : 'Save Changes',
                    variant: AppButtonVariant.primary,
                    onPressed: _save,
                  ),
                  AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.outlined,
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
