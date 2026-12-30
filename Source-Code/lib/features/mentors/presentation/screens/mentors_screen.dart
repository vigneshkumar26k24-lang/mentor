import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/mentors/presentation/widgets/mentor_card.dart';
import 'package:mentorio/shared/widgets/app_search_bar.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Displays searchable, filterable mentor directory with responsive grid layout.
class MentorsScreen extends StatefulWidget {
  const MentorsScreen({
    required this.controller,
    this.onOpenMentorDetail,
    this.onRequestSession,
    super.key,
  });

  final MentorsController controller;
  final ValueChanged<Mentor>? onOpenMentorDetail;
  final ValueChanged<Mentor>? onRequestSession;

  @override
  State<MentorsScreen> createState() => _MentorsScreenState();
}

class _MentorsScreenState extends State<MentorsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.controller.currentQuery;
    if (widget.controller.mentors == null && !widget.controller.isLoading) {
      widget.controller.loadMentors();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onConnect(Mentor mentor) {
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
    final screenType = Responsive.of(context);
    final crossAxisCount = switch (screenType) {
      DeviceScreenType.desktop => 2,
      DeviceScreenType.tablet => 2,
      DeviceScreenType.mobile => 1,
    };

    return ResponsiveContentContainer(
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final mentors = widget.controller.filteredMentors;
          final skills = widget.controller.availableSkills;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const AppSectionHeader(
                title: 'Discover Mentors',
                subtitle:
                    'Browse available mentors, inspect expertise, and view full details.',
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSearchBar(
                controller: _searchController,
                hintText: 'Search by name, role, company, or skill...',
                onChanged: (value) =>
                    widget.controller.loadMentors(query: value),
              ),
              const SizedBox(height: AppSpacing.md),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    FilterChip(
                      selected: widget.controller.availableOnly,
                      avatar: const Icon(Icons.check_circle_outline, size: 18),
                      label: const Text('Available Now'),
                      onSelected: widget.controller.setAvailableOnly,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      selected: widget.controller.selectedSkill == null,
                      label: const Text('All Expertise'),
                      onSelected: (_) =>
                          widget.controller.setSelectedSkill(null),
                    ),
                    for (final skill in skills) ...<Widget>[
                      const SizedBox(width: AppSpacing.sm),
                      ChoiceChip(
                        selected: widget.controller.selectedSkill == skill,
                        label: Text(skill),
                        onSelected: (selected) => widget.controller
                            .setSelectedSkill(selected ? skill : null),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Expanded(
                child: AsyncStateView<List<Mentor>>(
                  isLoading: widget.controller.isLoading,
                  data: mentors,
                  errorMessage: widget.controller.errorMessage,
                  isEmpty: mentors != null && mentors.isEmpty,
                  emptyIcon: Icons.person_search_rounded,
                  emptyTitle: 'No mentors match your filters',
                  emptyMessage:
                      'Try clearing your search or turning off the availability filter.',
                  onRetry: () {
                    _searchController.clear();
                    widget.controller.clearFilters();
                  },
                  builder: (context, items) {
                    if (crossAxisCount == 1) {
                      return ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final mentor = items[index];
                          return MentorCard(
                            mentor: mentor,
                            onViewDetails: widget.onOpenMentorDetail != null
                                ? () => widget.onOpenMentorDetail!(mentor)
                                : null,
                            onRequestSession: () => _onConnect(mentor),
                          );
                        },
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        const spacing = AppSpacing.md;
                        final cardWidth = (constraints.maxWidth -
                                spacing * (crossAxisCount - 1)) /
                            crossAxisCount;
                        return SingleChildScrollView(
                          child: Wrap(
                            spacing: spacing,
                            runSpacing: spacing,
                            children: items
                                .map(
                                  (mentor) => SizedBox(
                                    width: cardWidth,
                                    child: MentorCard(
                                      mentor: mentor,
                                      onViewDetails:
                                          widget.onOpenMentorDetail != null
                                              ? () => widget
                                                  .onOpenMentorDetail!(mentor)
                                              : null,
                                      onRequestSession: () =>
                                          _onConnect(mentor),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
