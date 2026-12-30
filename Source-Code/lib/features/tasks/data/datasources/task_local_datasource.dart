import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/features/home/domain/entities/dashboard_items.dart';

abstract interface class TaskLocalDataSource {
  Future<List<MentorshipTask>> fetchTasks();
}

class InMemoryTaskLocalDataSource implements TaskLocalDataSource {
  const InMemoryTaskLocalDataSource({
    this.simulatedDelay = AppConstants.simulatedLatency,
  });

  final Duration simulatedDelay;

  @override
  Future<List<MentorshipTask>> fetchTasks() async {
    if (simulatedDelay > Duration.zero) {
      await Future<void>.delayed(simulatedDelay);
    }

    final now = DateTime.now();
    return <MentorshipTask>[
      MentorshipTask(
        id: 't-1',
        title: 'Prepare architecture questions for Priya Nair',
        description:
            'List key trade-offs around repository boundaries and offline caching before the call.',
        dueDate: DateTime(now.year, now.month, now.day + 1),
        priority: 'high',
        status: TaskStatus.pending,
        sessionId: 's-1',
        sessionTopic: 'Clean Architecture Review',
        mentorId: 'm-1',
        createdByRole: 'user',
        updatedAt: now.subtract(const Duration(hours: 3)),
      ),
      MentorshipTask(
        id: 't-2',
        title: 'Share portfolio notes before design review',
        description:
            'Attach two accessible Material 3 screen mockups for feedback on contrast and spacing.',
        dueDate: DateTime(now.year, now.month, now.day + 2),
        priority: 'normal',
        status: TaskStatus.inProgress,
        sessionId: 's-2',
        sessionTopic: 'Material 3 Design Tokens',
        mentorId: 'm-2',
        createdByRole: 'mentor',
        createdByName: 'Daniel Brooks',
        updatedAt: now.subtract(const Duration(hours: 1)),
      ),
      MentorshipTask(
        id: 't-3',
        title: 'Update career interests in your profile',
        description:
            'Add target engineering leadership topics so mentors can tailor recommendations.',
        dueDate: DateTime(now.year, now.month, now.day + 4),
        priority: 'low',
        status: TaskStatus.pending,
        createdByRole: 'user',
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      MentorshipTask(
        id: 't-4',
        title: 'Write 6-month growth milestones',
        description:
            'Document three measurable technical goals discussed during the roadmap check-in.',
        dueDate: DateTime(now.year, now.month, now.day - 2),
        priority: 'normal',
        status: TaskStatus.completed,
        sessionId: 's-3',
        sessionTopic: 'Career Roadmap Check-In',
        mentorId: 'm-3',
        createdByRole: 'mentor',
        createdByName: 'Mei-Ling Zhou',
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
    ];
  }
}
