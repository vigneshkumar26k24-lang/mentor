import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';

/// Senior-friendly, overflow-safe mentor directory card with profile,
/// expertise, experience, availability hint, and actions.
class MentorCard extends StatelessWidget {
  const MentorCard({
    required this.mentor,
    this.onViewDetails,
    this.onRequestSession,
    super.key,
  });

  final Mentor mentor;
  final VoidCallback? onViewDetails;
  final VoidCallback? onRequestSession;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final starColor = isDark ? AppColors.warningDark : AppColors.tertiary;

    return AppCard(
      onTap: onViewDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppAvatar(
                name: mentor.name,
                photoUrl: mentor.photoUrl,
                radius: 30,
              ),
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
                    if (mentor.experienceYears > 0 ||
                        mentor.location.isNotEmpty) ...<Widget>[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        <String>[
                          if (mentor.experienceYears > 0)
                            '${mentor.experienceYears} yrs experience',
                          if (mentor.location.isNotEmpty) mentor.location,
                        ].join(' • '),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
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
          if (mentor.bio.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              mentor.bio,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: mentor.skills
                .map((skill) => Chip(label: Text(skill)))
                .toList(),
          ),
          if (mentor.availabilitySlots.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Icon(
                  Icons.schedule_rounded,
                  size: 18,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    mentor.availabilitySlots.first,
                    style: theme.textTheme.labelSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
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
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: <Widget>[
                    if (onViewDetails != null)
                      AppButton(
                        label: 'View Details',
                        icon: Icons.person_search_outlined,
                        variant: AppButtonVariant.outlined,
                        onPressed: onViewDetails,
                      ),
                    AppButton(
                      label: mentor.isAvailable ? 'Connect' : 'Waitlist',
                      icon: Icons.calendar_today_rounded,
                      variant: mentor.isAvailable
                          ? AppButtonVariant.primary
                          : AppButtonVariant.tonal,
                      onPressed: onRequestSession,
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
}
