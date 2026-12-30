import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';

/// Senior-friendly, overflow-safe card displaying a mentor's profile & skills.
class MentorCard extends StatelessWidget {
  const MentorCard({
    required this.mentor,
    this.onRequestSession,
    super.key,
  });

  final Mentor mentor;
  final VoidCallback? onRequestSession;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final starColor = isDark ? AppColors.warningDark : AppColors.tertiary;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppAvatar(name: mentor.name, radius: 28),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      mentor.name,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${mentor.role} • ${mentor.company}',
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppStatusBadge(
                      label: mentor.isAvailable ? 'Available' : 'Waitlist',
                      tone: mentor.isAvailable
                          ? AppStatusTone.success
                          : AppStatusTone.warning,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: mentor.skills
                .map((skill) => Chip(label: Text(skill)))
                .toList(),
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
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
                    Icon(Icons.star_rounded, size: 22, color: starColor),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      mentor.rating.toStringAsFixed(1),
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      '${mentor.sessionsCompleted} sessions',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
                AppButton(
                  label: 'Connect',
                  icon: Icons.calendar_today_rounded,
                  variant: AppButtonVariant.primary,
                  onPressed: onRequestSession,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
