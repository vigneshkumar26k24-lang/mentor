import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/empty_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Full accessible mentor profile displaying bio, expertise, experience,
/// weekly availability schedule, and contact information.
class MentorDetailScreen extends StatefulWidget {
  const MentorDetailScreen({
    required this.mentorId,
    required this.controller,
    required this.onBack,
    this.onRequestSession,
    super.key,
  });

  final String mentorId;
  final MentorsController controller;
  final VoidCallback onBack;
  final ValueChanged<Mentor>? onRequestSession;

  @override
  State<MentorDetailScreen> createState() => _MentorDetailScreenState();
}

class _MentorDetailScreenState extends State<MentorDetailScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.mentors == null && !widget.controller.isLoading) {
      widget.controller.loadMentors();
    }
  }

  Future<void> _copyContact(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label copied to clipboard.')),
    );
  }

  void _requestSession(Mentor mentor) {
    final callback = widget.onRequestSession;
    if (callback != null) {
      callback(mentor);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          mentor.isAvailable
              ? 'Session request sent to ${mentor.name}.'
              : 'Added to the waitlist for ${mentor.name}.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final starColor = isDark ? AppColors.warningDark : AppColors.tertiary;
    final isMobile = Responsive.isMobile(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mentor Profile'),
        leading: IconButton(
          tooltip: 'Back to mentor directory',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: widget.onBack,
        ),
      ),
      body: ResponsiveContentContainer(
        maxWidth: 880,
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            if (widget.controller.isLoading &&
                widget.controller.mentors == null) {
              return const Center(child: CircularProgressIndicator());
            }

            final mentor = widget.controller.findById(widget.mentorId);
            if (mentor == null) {
              return EmptyStateView(
                icon: Icons.person_off_outlined,
                title: 'Mentor not found',
                message: 'This mentor profile may have moved or been removed.',
                actionLabel: 'Back to Directory',
                onAction: widget.onBack,
              );
            }

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // --- Header card ---
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Wrap(
                          spacing: AppSpacing.lg,
                          runSpacing: AppSpacing.md,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: <Widget>[
                            AppAvatar(
                              name: mentor.name,
                              photoUrl: mentor.photoUrl,
                              radius: 44,
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 200),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    mentor.name,
                                    style: theme.textTheme.headlineSmall,
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    '${mentor.role} • ${mentor.company}',
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                  if (mentor.location.isNotEmpty) ...<Widget>[
                                    const SizedBox(height: AppSpacing.xxs),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 18,
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          mentor.location,
                                          style: theme.textTheme.bodyMedium,
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.sm),
                                  AppStatusBadge(
                                    label: mentor.isAvailable
                                        ? 'Available for Sessions'
                                        : 'Currently on Waitlist',
                                    tone: mentor.isAvailable
                                        ? AppStatusTone.success
                                        : AppStatusTone.warning,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        const Divider(),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.xl,
                          runSpacing: AppSpacing.md,
                          children: <Widget>[
                            _QuickStat(
                              icon: Icons.star_rounded,
                              iconColor: starColor,
                              value: mentor.rating.toStringAsFixed(1),
                              label: 'Rating',
                            ),
                            _QuickStat(
                              icon: Icons.work_history_outlined,
                              iconColor: theme.colorScheme.primary,
                              value: '${mentor.experienceYears} yrs',
                              label: 'Experience',
                            ),
                            _QuickStat(
                              icon: Icons.check_circle_outline_rounded,
                              iconColor: isDark
                                  ? AppColors.successDark
                                  : AppColors.success,
                              value: '${mentor.sessionsCompleted}',
                              label: 'Sessions',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // --- About ---
                  if (mentor.bio.isNotEmpty) ...<Widget>[
                    const AppSectionHeader(
                      title: 'About',
                      subtitle: 'Background and mentoring style.',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AppCard(
                      child: Text(
                        mentor.bio,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                  ],

                  // --- Expertise & Languages ---
                  const AppSectionHeader(
                    title: 'Expertise & Languages',
                    subtitle: 'Topics this mentor can help you grow in.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Areas of Expertise',
                            style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: mentor.skills
                              .map((skill) => Chip(label: Text(skill)))
                              .toList(),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text('Languages', style: theme.textTheme.titleSmall),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: mentor.languages
                              .map(
                                (language) => Chip(
                                  avatar: const Icon(
                                    Icons.translate_rounded,
                                    size: 16,
                                  ),
                                  label: Text(language),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // --- Availability ---
                  const AppSectionHeader(
                    title: 'Availability',
                    subtitle: 'Preferred weekly mentoring windows.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: mentor.availabilitySlots.isEmpty
                        ? Text(
                            'Contact the mentor to arrange a time.',
                            style: theme.textTheme.bodyMedium,
                          )
                        : Column(
                            children: <Widget>[
                              for (var i = 0;
                                  i < mentor.availabilitySlots.length;
                                  i++) ...<Widget>[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.sm,
                                  ),
                                  child: Row(
                                    children: <Widget>[
                                      Icon(
                                        Icons.schedule_rounded,
                                        color: theme.colorScheme.primary,
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      Expanded(
                                        child: Text(
                                          mentor.availabilitySlots[i],
                                          style: theme.textTheme.bodyLarge,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (i < mentor.availabilitySlots.length - 1)
                                  const Divider(),
                              ],
                            ],
                          ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // --- Contact Information ---
                  const AppSectionHeader(
                    title: 'Contact Information',
                    subtitle: 'Tap any copy button to copy contact details.',
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppCard(
                    child: Column(
                      children: <Widget>[
                        _ContactRow(
                          icon: Icons.email_outlined,
                          label: 'Email',
                          value: mentor.email,
                          onCopy: mentor.email.isNotEmpty
                              ? () => _copyContact('Email', mentor.email)
                              : null,
                        ),
                        const Divider(),
                        _ContactRow(
                          icon: Icons.phone_outlined,
                          label: 'Phone',
                          value: mentor.phone,
                          onCopy: mentor.phone.isNotEmpty
                              ? () => _copyContact('Phone', mentor.phone)
                              : null,
                        ),
                        const Divider(),
                        _ContactRow(
                          icon: Icons.link_rounded,
                          label: 'LinkedIn',
                          value: mentor.linkedinUrl,
                          onCopy: mentor.linkedinUrl.isNotEmpty
                              ? () =>
                                  _copyContact('LinkedIn', mentor.linkedinUrl)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // --- Primary actions ---
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: <Widget>[
                      SizedBox(
                        width: isMobile ? double.infinity : null,
                        child: AppButton(
                          label: mentor.isAvailable
                              ? 'Request a Session'
                              : 'Join Waitlist',
                          icon: Icons.calendar_today_rounded,
                          variant: AppButtonVariant.primary,
                          isLarge: true,
                          onPressed: () => _requestSession(mentor),
                        ),
                      ),
                      SizedBox(
                        width: isMobile ? double.infinity : null,
                        child: AppButton(
                          label: 'Back to Directory',
                          icon: Icons.arrow_back_rounded,
                          variant: AppButtonVariant.outlined,
                          isLarge: true,
                          onPressed: widget.onBack,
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

class _QuickStat extends StatelessWidget {
  const _QuickStat({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, color: iconColor, size: 26),
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(value, style: textTheme.titleMedium),
            Text(label, style: textTheme.labelSmall),
          ],
        ),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onCopy,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final display = value.isNotEmpty ? value : 'Not provided';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: theme.textTheme.labelSmall),
                Text(
                  display,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: value.isNotEmpty
                        ? theme.colorScheme.onSurface
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (onCopy != null)
            IconButton(
              tooltip: 'Copy $label',
              icon: const Icon(Icons.copy_rounded),
              onPressed: onCopy,
            ),
        ],
      ),
    );
  }
}
