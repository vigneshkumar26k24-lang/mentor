import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/widgets/session_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Admin oversight screen displaying all scheduled and completed sessions.
class AdminSessionsScreen extends StatefulWidget {
  const AdminSessionsScreen({
    required this.controller,
    super.key,
  });

  final SessionsController controller;

  @override
  State<AdminSessionsScreen> createState() => _AdminSessionsScreenState();
}

class _AdminSessionsScreenState extends State<AdminSessionsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.controller.sessions == null && !widget.controller.isLoading) {
      widget.controller.loadSessions();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveContentContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const AppSectionHeader(
            title: 'All Sessions',
            subtitle: 'Monitor platform-wide mentorship session activity.',
          ),
          const SizedBox(height: AppSpacing.lg),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) {
                final sessions = widget.controller.sessions;
                return AsyncStateView<List<MentorshipSession>>(
                  isLoading: widget.controller.isLoading,
                  data: sessions,
                  errorMessage: widget.controller.errorMessage,
                  isEmpty: sessions != null && sessions.isEmpty,
                  emptyIcon: Icons.event_busy_outlined,
                  emptyTitle: 'No sessions found',
                  emptyMessage: 'Scheduled sessions will appear here.',
                  onRetry: widget.controller.loadSessions,
                  builder: (context, items) {
                    return ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (context, index) {
                        final session = items[index];
                        return SessionCard(
                          session: session,
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Inspecting "${session.topic}" with ${session.mentorName}.',
                                ),
                              ),
                            );
                          },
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
