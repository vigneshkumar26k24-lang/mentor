import 'package:flutter/material.dart';
import 'package:mentorio/core/theme/app_spacing.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/sessions/presentation/widgets/session_card.dart';
import 'package:mentorio/shared/widgets/app_section_header.dart';
import 'package:mentorio/shared/widgets/async_state_view.dart';
import 'package:mentorio/shared/widgets/responsive_layout.dart';

/// Displays scheduled and completed mentorship sessions.
class SessionsScreen extends StatefulWidget {
  const SessionsScreen({
    required this.controller,
    super.key,
  });

  final SessionsController controller;

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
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
            title: 'Your Sessions',
            subtitle: 'Track upcoming meetings and past mentorship notes.',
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
                  emptyIcon: Icons.calendar_today_outlined,
                  emptyTitle: 'No sessions scheduled',
                  emptyMessage:
                      'Browse mentors to book your first mentorship session.',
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
                                  'Session details for "${session.topic}" coming in Phase 2.',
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
