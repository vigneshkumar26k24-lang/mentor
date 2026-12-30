import 'package:flutter/material.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/profile/domain/entities/user_profile.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';
import 'package:provider/provider.dart';

/// Displays the learner's profile summary and learning goals responsively.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    required this.onOpenSettings,
    super.key,
  });

  final VoidCallback onOpenSettings;

  static const UserProfile _sampleProfile = UserProfile(
    id: 'u-1',
    name: 'Alex Morgan',
    role: 'Product Engineer (Mentee)',
    email: 'alex.morgan@mentorio.example',
    goals: <String>[
      'Clean Architecture',
      'Cross-Platform Flutter',
      'System Design',
    ],
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isMobile = Responsive.isMobile(context);
    final activeProfile =
        context.watch<AuthController>().currentProfile ?? _sampleProfile;

    return ResponsiveContentContainer(
      maxWidth: 840,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const AppSectionHeader(
              title: 'Profile',
              subtitle: 'Manage your mentorship identity and focus areas.',
            ),
            const SizedBox(height: AppSpacing.lg),
            AppCard(
              child: Wrap(
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.md,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  AppAvatar(name: activeProfile.name, radius: 36),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 180),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          activeProfile.name,
                          style: textTheme.headlineSmall,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          activeProfile.role == 'user'
                              ? 'Mentorio Member'
                              : activeProfile.role,
                          style: textTheme.bodyLarge,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          activeProfile.email,
                          style: textTheme.bodyMedium,
                        ),
                        if (activeProfile.phone.isNotEmpty) ...<Widget>[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            activeProfile.phone,
                            style: textTheme.bodyMedium,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        const AppStatusBadge(
                          label: 'User',
                          tone: AppStatusTone.info,
                          icon: Icons.person_rounded,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppSectionHeader(
              title: 'Learning Goals',
              subtitle: 'Used to personalize mentor recommendations.',
            ),
            const SizedBox(height: AppSpacing.md),
            AppCard(
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: (activeProfile.goals.isNotEmpty
                        ? activeProfile.goals
                        : _sampleProfile.goals)
                    .map((goal) => Chip(label: Text(goal)))
                    .toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Open Settings & Text Size',
              icon: Icons.settings_rounded,
              variant: AppButtonVariant.primary,
              isLarge: true,
              isExpanded: isMobile,
              onPressed: onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }
}
