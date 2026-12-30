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

/// Displays searchable list/grid of mentors with responsive column layout.
class MentorsScreen extends StatefulWidget {
  const MentorsScreen({
    required this.controller,
    super.key,
  });

  final MentorsController controller;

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Session requests with ${mentor.name} will be enabled in Phase 2.',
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const AppSectionHeader(
            title: 'Discover Mentors',
            subtitle: 'Find experienced practitioners matched to your goals.',
          ),
          const SizedBox(height: AppSpacing.lg),
          AppSearchBar(
            controller: _searchController,
            hintText: 'Search by name, role, company, or skill...',
            onChanged: (value) => widget.controller.loadMentors(query: value),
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
                  emptyIcon: Icons.person_search_rounded,
                  emptyTitle: 'No mentors match your search',
                  emptyMessage:
                      'Try a different keyword such as Flutter, UX, or Architecture.',
                  onRetry: () {
                    _searchController.clear();
                    widget.controller.loadMentors(query: '');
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
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
