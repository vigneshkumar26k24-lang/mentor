import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';

/// Reusable card displaying a mentor's summary and key skills.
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
    final textTheme = Theme.of(context).textTheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AppAvatar(name: mentor.name, radius: 24),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      mentor.name,
                      style: textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${mentor.role} • ${mentor.company}',
                      style: textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              AppStatusBadge(
                label: mentor.isAvailable ? 'Available' : 'Waitlist',
                tone: mentor.isAvailable
                    ? AppStatusTone.success
                    : AppStatusTone.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: mentor.skills
                .map(
                  (skill) => Chip(
                    label: Text(skill),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              const Icon(
                Icons.star_rounded,
                size: 18,
                color: AppColors.tertiary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                mentor.rating.toStringAsFixed(1),
                style: textTheme.labelLarge,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  '${mentor.sessionsCompleted} sessions',
                  style: textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppButton(
                label: 'Connect',
                variant: AppButtonVariant.tonal,
                onPressed: onRequestSession,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
