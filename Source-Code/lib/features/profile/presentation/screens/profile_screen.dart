import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/profile/presentation/controllers/profile_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Displays the user's complete Mentorio profile with photo, contact details,
/// career interests, education, and employment information.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    required this.profileController,
    required this.onEditProfile,
    required this.onOpenSettings,
    super.key,
  });

  final ProfileController profileController;
  final VoidCallback onEditProfile;
  final VoidCallback onOpenSettings;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    widget.profileController.loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final isMobile = Responsive.isMobile(context);

    return ResponsiveContentContainer(
      maxWidth: 860,
      child: ListenableBuilder(
        listenable: widget.profileController,
        builder: (context, _) {
          final profile = widget.profileController.profile;
          final interests = profile.careerInterests.isNotEmpty
              ? profile.careerInterests
              : profile.goals;

          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                AppSectionHeader(
                  title: 'Profile',
                  subtitle: 'Manage your personal details and career focus.',
                  actionLabel: isMobile ? null : 'Edit Profile',
                  onActionPressed: isMobile ? null : widget.onEditProfile,
                ),
                const SizedBox(height: AppSpacing.lg),
                if (widget.profileController.isLoading)
                  const Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: LinearProgressIndicator(),
                  ),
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
                            name: profile.name,
                            photoUrl: profile.photoUrl,
                            imageBytes:
                                widget.profileController.localPhotoBytes,
                            radius: 40,
                          ),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 180),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  profile.name.isNotEmpty
                                      ? profile.name
                                      : 'Unnamed User',
                                  style: textTheme.headlineSmall,
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                if (profile.employmentTitle.isNotEmpty ||
                                    profile.employmentCompany.isNotEmpty)
                                  Text(
                                    <String>[
                                      profile.employmentTitle,
                                      profile.employmentCompany,
                                    ]
                                        .where((part) => part.isNotEmpty)
                                        .join(' • '),
                                    style: textTheme.bodyLarge,
                                  )
                                else
                                  Text(
                                    'Mentorio Member',
                                    style: textTheme.bodyLarge,
                                  ),
                                const SizedBox(height: AppSpacing.sm),
                                AppStatusBadge(
                                  label:
                                      profile.role == 'admin' ? 'Admin' : 'User',
                                  tone: profile.role == 'admin'
                                      ? AppStatusTone.warning
                                      : AppStatusTone.info,
                                  icon: profile.role == 'admin'
                                      ? Icons.verified_user_outlined
                                      : Icons.person_rounded,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (profile.bio.isNotEmpty) ...<Widget>[
                        const SizedBox(height: AppSpacing.lg),
                        const Divider(),
                        const SizedBox(height: AppSpacing.md),
                        Text(profile.bio, style: textTheme.bodyLarge),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const AppSectionHeader(
                  title: 'Contact Details',
                  subtitle: 'How mentors and organizers can reach you.',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    children: <Widget>[
                      _DetailRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: profile.email,
                      ),
                      const Divider(),
                      _DetailRow(
                        icon: Icons.phone_outlined,
                        label: 'Phone',
                        value: profile.phone.isNotEmpty
                            ? profile.phone
                            : 'Not added yet',
                      ),
                      const Divider(),
                      _DetailRow(
                        icon: Icons.location_on_outlined,
                        label: 'Location',
                        value: profile.location.isNotEmpty
                            ? profile.location
                            : 'Not added yet',
                      ),
                      const Divider(),
                      _DetailRow(
                        icon: Icons.link_rounded,
                        label: 'Website / LinkedIn',
                        value: profile.websiteUrl.isNotEmpty
                            ? profile.websiteUrl
                            : 'Not added yet',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const AppSectionHeader(
                  title: 'Career Interests',
                  subtitle: 'Used to match you with relevant mentors.',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: interests.isEmpty
                      ? Text(
                          'Add career interests by editing your profile.',
                          style: textTheme.bodyMedium,
                        )
                      : Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: interests
                              .map((interest) => Chip(label: Text(interest)))
                              .toList(),
                        ),
                ),
                const SizedBox(height: AppSpacing.xl),
                const AppSectionHeader(
                  title: 'Education & Employment',
                  subtitle: 'Your academic and professional background.',
                ),
                const SizedBox(height: AppSpacing.md),
                AppCard(
                  child: Column(
                    children: <Widget>[
                      _DetailRow(
                        icon: Icons.school_outlined,
                        label: 'Education',
                        value: _joinParts(
                          profile.educationDegree,
                          profile.educationInstitution,
                        ),
                      ),
                      const Divider(),
                      _DetailRow(
                        icon: Icons.work_outline_rounded,
                        label: 'Employment',
                        value: _joinParts(
                          profile.employmentTitle,
                          profile.employmentCompany,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                Wrap(
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: <Widget>[
                    SizedBox(
                      width: isMobile ? double.infinity : null,
                      child: AppButton(
                        label: 'Edit Profile',
                        icon: Icons.edit_outlined,
                        variant: AppButtonVariant.primary,
                        isLarge: true,
                        onPressed: widget.onEditProfile,
                      ),
                    ),
                    SizedBox(
                      width: isMobile ? double.infinity : null,
                      child: AppButton(
                        label: 'Settings & Text Size',
                        icon: Icons.settings_rounded,
                        variant: AppButtonVariant.outlined,
                        isLarge: true,
                        onPressed: widget.onOpenSettings,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _joinParts(String primary, String secondary) {
    final parts = <String>[primary, secondary]
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return 'Not added yet';
    }
    return parts.join(' — ');
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEmpty = value == 'Not added yet';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            icon,
            color: theme.colorScheme.primary,
            size: AppTouchTargets.iconSize,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: theme.textTheme.labelSmall),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: isEmpty
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
