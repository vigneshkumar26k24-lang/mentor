import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_colors.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/core/utils/responsive.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/meeting_history_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/widgets/session_card.dart';
import 'package:mentorio/shared/widgets/app_button.dart';
import 'package:mentorio/shared/widgets/app_card.dart';
import 'package:mentorio/shared/widgets/app_search_bar.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/app_status_badge.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Searchable, filterable meeting history screen displaying upcoming, pending,
/// completed, and cancelled mentorship meetings with quick access to full
/// meeting details.
class MeetingHistoryScreen extends StatefulWidget {
  const MeetingHistoryScreen({
    required this.sessionsController,
    required this.onOpenMeetingDetail,
    this.agendaController,
    this.historyController,
    this.onBack,
    this.onBookMeeting,
    this.initialStatusFilter,
    super.key,
  });

  final SessionsController sessionsController;
  final AgendaController? agendaController;
  final MeetingHistoryController? historyController;
  final ValueChanged<MentorshipSession> onOpenMeetingDetail;
  final VoidCallback? onBack;
  final VoidCallback? onBookMeeting;
  final SessionStatus? initialStatusFilter;

  @override
  State<MeetingHistoryScreen> createState() => _MeetingHistoryScreenState();
}

class _MeetingHistoryScreenState extends State<MeetingHistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final MeetingHistoryController _historyController;
  late final bool _ownsHistoryController;

  @override
  void initState() {
    super.initState();
    _ownsHistoryController = widget.historyController == null;
    _historyController =
        widget.historyController ?? MeetingHistoryController();
    if (widget.initialStatusFilter != null) {
      _historyController.setStatusFilter(widget.initialStatusFilter);
    }
    _searchController.text = _historyController.searchQuery;

    if (widget.sessionsController.sessions == null &&
        !widget.sessionsController.isLoading) {
      widget.sessionsController.loadSessions();
    }
    final agendas = widget.agendaController;
    if (agendas != null &&
        agendas.agendasBySessionId.isEmpty &&
        !agendas.isLoading) {
      agendas.loadAllAgendas();
    }
  }

  @override
  void didUpdateWidget(covariant MeetingHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStatusFilter != widget.initialStatusFilter) {
      _historyController.setStatusFilter(widget.initialStatusFilter);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsHistoryController) {
      _historyController.dispose();
    }
    super.dispose();
  }

  void _clearAllFilters() {
    _searchController.clear();
    _historyController.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      widget.sessionsController,
      _historyController,
      if (widget.agendaController != null) widget.agendaController!,
    ];

    final content = ResponsiveContentContainer(
      maxWidth: 960,
      child: ListenableBuilder(
        listenable: Listenable.merge(listenables),
        builder: (context, _) {
          final allSessions = widget.sessionsController.sessions;
          final filtered =
              allSessions != null ? _historyController.apply(allSessions) : null;
          final counts = allSessions != null
              ? _historyController.countsByStatus(allSessions)
              : const <SessionStatus, int>{
                  SessionStatus.upcoming: 0,
                  SessionStatus.requested: 0,
                  SessionStatus.completed: 0,
                  SessionStatus.cancelled: 0,
                };
          final mentors = allSessions != null
              ? _historyController.availableMentors(allSessions)
              : const <String>[];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppSectionHeader(
                title: 'Meeting History',
                subtitle:
                    'Review upcoming, pending, completed, and cancelled meetings.',
                actionLabel:
                    widget.onBookMeeting != null ? 'Book Meeting' : null,
                onActionPressed: widget.onBookMeeting,
              ),
              const SizedBox(height: AppSpacing.md),

              // --- Status summary overview ---
              if (allSessions != null) ...<Widget>[
                _HistorySummaryCard(
                  totalCount: allSessions.length,
                  upcomingCount: counts[SessionStatus.upcoming] ?? 0,
                  pendingCount: counts[SessionStatus.requested] ?? 0,
                  completedCount: counts[SessionStatus.completed] ?? 0,
                  cancelledCount: counts[SessionStatus.cancelled] ?? 0,
                  activeFilter: _historyController.statusFilter,
                  onSelectStatus: _historyController.setStatusFilter,
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              // --- Search bar ---
              AppSearchBar(
                controller: _searchController,
                hintText: 'Search by topic, mentor, purpose, or notes...',
                onChanged: _historyController.setSearchQuery,
                onClear: () => _historyController.setSearchQuery(''),
              ),
              const SizedBox(height: AppSpacing.md),

              // --- Status filter chips ---
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: <Widget>[
                    ChoiceChip(
                      label: Text('All (${allSessions?.length ?? 0})'),
                      selected: _historyController.statusFilter == null,
                      onSelected: (_) =>
                          _historyController.setStatusFilter(null),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: Text(
                        'Upcoming (${counts[SessionStatus.upcoming] ?? 0})',
                      ),
                      selected: _historyController.statusFilter ==
                          SessionStatus.upcoming,
                      onSelected: (_) => _historyController
                          .setStatusFilter(SessionStatus.upcoming),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: Text(
                        'Pending (${counts[SessionStatus.requested] ?? 0})',
                      ),
                      selected: _historyController.statusFilter ==
                          SessionStatus.requested,
                      onSelected: (_) => _historyController
                          .setStatusFilter(SessionStatus.requested),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: Text(
                        'Completed (${counts[SessionStatus.completed] ?? 0})',
                      ),
                      selected: _historyController.statusFilter ==
                          SessionStatus.completed,
                      onSelected: (_) => _historyController
                          .setStatusFilter(SessionStatus.completed),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    ChoiceChip(
                      label: Text(
                        'Cancelled (${counts[SessionStatus.cancelled] ?? 0})',
                      ),
                      selected: _historyController.statusFilter ==
                          SessionStatus.cancelled,
                      onSelected: (_) => _historyController
                          .setStatusFilter(SessionStatus.cancelled),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),

              // --- Secondary filters: Mentor, Date range, Sort ---
              _SecondaryFiltersBar(
                controller: _historyController,
                mentors: mentors,
                onClearAll: _clearAllFilters,
              ),
              const SizedBox(height: AppSpacing.md),

              if (allSessions != null && filtered != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Showing ${filtered.length} of ${allSessions.length} meeting(s)',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                      if (_historyController.hasActiveFilters)
                        TextButton.icon(
                          onPressed: _clearAllFilters,
                          icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
                          label: const Text('Clear Filters'),
                        ),
                    ],
                  ),
                ),

              // --- Results list ---
              Expanded(
                child: AsyncStateView<List<MentorshipSession>>(
                  isLoading: widget.sessionsController.isLoading,
                  data: filtered,
                  errorMessage: widget.sessionsController.errorMessage,
                  isEmpty: filtered != null && filtered.isEmpty,
                  emptyIcon: Icons.history_toggle_off_rounded,
                  emptyTitle: _historyController.hasActiveFilters
                      ? 'No meetings match your filters'
                      : 'No meeting history yet',
                  emptyMessage: _historyController.hasActiveFilters
                      ? 'Try adjusting your search query, status, mentor, or date range.'
                      : 'Booked, completed, pending, and cancelled meetings will appear here.',
                  onRetry: _historyController.hasActiveFilters
                      ? _clearAllFilters
                      : widget.sessionsController.loadSessions,
                  builder: (context, items) {
                    return RefreshIndicator(
                      onRefresh: widget.sessionsController.loadSessions,
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, index) {
                          final session = items[index];
                          final hasAgenda = widget.agendaController
                                  ?.hasAgenda(session.id) ??
                              false;
                          return SessionCard(
                            session: session,
                            hasAgenda: hasAgenda,
                            onTap: () => widget.onOpenMeetingDetail(session),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );

    if (widget.onBack != null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Meeting History'),
          leading: IconButton(
            tooltip: 'Back',
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: widget.onBack,
          ),
        ),
        body: content,
      );
    }

    return content;
  }
}

class _HistorySummaryCard extends StatelessWidget {
  const _HistorySummaryCard({
    required this.totalCount,
    required this.upcomingCount,
    required this.pendingCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.activeFilter,
    required this.onSelectStatus,
  });

  final int totalCount;
  final int upcomingCount;
  final int pendingCount;
  final int completedCount;
  final int cancelledCount;
  final SessionStatus? activeFilter;
  final ValueChanged<SessionStatus?> onSelectStatus;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$totalCount Total Meeting(s)',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              _SummaryPill(
                label: '$upcomingCount Upcoming',
                tone: AppStatusTone.info,
                icon: Icons.schedule_rounded,
                isSelected: activeFilter == SessionStatus.upcoming,
                onTap: () => onSelectStatus(
                  activeFilter == SessionStatus.upcoming
                      ? null
                      : SessionStatus.upcoming,
                ),
              ),
              _SummaryPill(
                label: '$pendingCount Pending',
                tone: AppStatusTone.warning,
                icon: Icons.hourglass_top_rounded,
                isSelected: activeFilter == SessionStatus.requested,
                onTap: () => onSelectStatus(
                  activeFilter == SessionStatus.requested
                      ? null
                      : SessionStatus.requested,
                ),
              ),
              _SummaryPill(
                label: '$completedCount Completed',
                tone: AppStatusTone.success,
                icon: Icons.check_circle_rounded,
                isSelected: activeFilter == SessionStatus.completed,
                onTap: () => onSelectStatus(
                  activeFilter == SessionStatus.completed
                      ? null
                      : SessionStatus.completed,
                ),
              ),
              _SummaryPill(
                label: '$cancelledCount Cancelled',
                tone: AppStatusTone.error,
                icon: Icons.cancel_rounded,
                isSelected: activeFilter == SessionStatus.cancelled,
                onTap: () => onSelectStatus(
                  activeFilter == SessionStatus.cancelled
                      ? null
                      : SessionStatus.cancelled,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.tone,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final AppStatusTone tone;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor =
        isDark ? AppColors.primaryLight : AppColors.primary;

    return InkWell(
      borderRadius: AppRadius.fullBorder,
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.fullBorder,
          border: isSelected
              ? Border.all(color: borderColor, width: 2)
              : null,
        ),
        child: Padding(
          padding: EdgeInsets.all(isSelected ? 2 : 0),
          child: AppStatusBadge(
            label: label,
            tone: tone,
            icon: icon,
          ),
        ),
      ),
    );
  }
}

class _SecondaryFiltersBar extends StatelessWidget {
  const _SecondaryFiltersBar({
    required this.controller,
    required this.mentors,
    required this.onClearAll,
  });

  final MeetingHistoryController controller;
  final List<String> mentors;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);

    final mentorDropdown = mentors.isEmpty
        ? null
        : SizedBox(
            width: isMobile ? double.infinity : 220,
            child: DropdownButtonFormField<String?>(
              key: ValueKey<String?>('history-mentor-${controller.mentorFilter}'),
              initialValue: controller.mentorFilter,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Mentor',
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              items: <DropdownMenuItem<String?>>[
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All Mentors'),
                ),
                ...mentors.map(
                  (name) => DropdownMenuItem<String?>(
                    value: name,
                    child: Text(name, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: controller.setMentorFilter,
            ),
          );

    final sortDropdown = SizedBox(
      width: isMobile ? double.infinity : 190,
      child: DropdownButtonFormField<MeetingHistorySort>(
        key: ValueKey<MeetingHistorySort>(controller.sortOrder),
        initialValue: controller.sortOrder,
        isExpanded: true,
        decoration: const InputDecoration(
          labelText: 'Sort By',
          contentPadding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          prefixIcon: Icon(Icons.sort_rounded),
        ),
        items: MeetingHistorySort.values
            .map(
              (order) => DropdownMenuItem<MeetingHistorySort>(
                value: order,
                child: Text(order.label, overflow: TextOverflow.ellipsis),
              ),
            )
            .toList(),
        onChanged: (value) {
          if (value != null) {
            controller.setSortOrder(value);
          }
        },
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (mentorDropdown != null) mentorDropdown,
            sortDropdown,
            if (controller.hasActiveFilters && !isMobile)
              AppButton(
                label: 'Reset',
                icon: Icons.refresh_rounded,
                variant: AppButtonVariant.text,
                onPressed: onClearAll,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              for (var i = 0;
                  i < MeetingDateRangeFilter.values.length;
                  i++) ...<Widget>[
                ChoiceChip(
                  label: Text(MeetingDateRangeFilter.values[i].label),
                  selected: controller.dateRange ==
                      MeetingDateRangeFilter.values[i],
                  onSelected: (_) => controller
                      .setDateRange(MeetingDateRangeFilter.values[i]),
                ),
                if (i < MeetingDateRangeFilter.values.length - 1)
                  const SizedBox(width: AppSpacing.sm),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
