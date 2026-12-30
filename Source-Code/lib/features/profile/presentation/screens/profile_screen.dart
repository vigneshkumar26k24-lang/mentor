import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/profile/domain/entities/user_profile.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Displays the learner's profile summary and learning goals.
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

    return ResponsiveContentContainer(
      maxWidth: 800,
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
              child: Row(
                children: <Widget>[
                  AppAvatar(name: _sampleProfile.name, radius: 32),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(_sampleProfile.name, style: textTheme.titleLarge),
                        Text(
                          _sampleProfile.role,
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _sampleProfile.email,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const AppStatusBadge(
                    label: 'Mentee',
                    tone: AppStatusTone.info,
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
                children: _sampleProfile.goals
                    .map(
                      (goal) => Chip(label: Text(goal)),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Open Settings',
              icon: Icons.settings_outlined,
              variant: AppButtonVariant.outlined,
              onPressed: onOpenSettings,
            ),
          ],
        ),
      ),
    );
  }
}
