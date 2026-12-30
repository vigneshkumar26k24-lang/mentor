import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/shared/widgets/app_avatar.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin mentor review and management screen.
class AdminMentorsScreen extends StatefulWidget {
  const AdminMentorsScreen({
    required this.controller,
    super.key,
  });

  final MentorsController controller;

  @override
  State<AdminMentorsScreen> createState() => _AdminMentorsScreenState();
}

class _AdminMentorsScreenState extends State<AdminMentorsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.mentors == null && !widget.controller.isLoading) {
      widget.controller.loadMentors();
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ResponsiveContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const AppSectionHeader(
            title: 'Mentor Approvals',
            subtitle: 'Review mentor profiles, ratings, and availability.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                final mentors = widget.controller.mentors;
                return AsyncStateView<List<Mentor>>(
                  isLoading: widget.controller.isLoading,
                  data: mentors,
                  errorMessage: widget.controller.errorMessage,
                  isEmpty: mentors != null && mentors.isEmpty,
                  emptyIcon: Icons.workspace_premium_outlined,
                  emptyTitle: 'No mentor records yet',
                  emptyMessage: 'Mentors will appear here once submitted.',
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
                                          AppStatusBadge(
                                            label: mentor.isAvailable
                                                ? 'Approved'
                                                : 'Needs Review',
                                            tone: mentor.isAvailable
                                                ? AppStatusTone.success
                                                : AppStatusTone.warning,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                AppButton(
                                  label: mentor.isAvailable
                                      ? 'Manage'
                                      : 'Approve',
                                  icon: mentor.isAvailable
                                      ? Icons.edit_outlined
                                      : Icons.check_circle_outline_rounded,
                                  variant: mentor.isAvailable
                                      ? AppButtonVariant.outlined
                                      : AppButtonVariant.primary,
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          '${mentor.isAvailable ? 'Managing' : 'Approved'} ${mentor.name} (connect Firestore write in next phase).',
                                        ),
                                      ),
                                    );
                                  },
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
