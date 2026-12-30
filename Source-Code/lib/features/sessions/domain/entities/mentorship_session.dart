enum SessionStatus {
  upcoming,
  completed,
  cancelled,
}

/// Domain entity representing a mentorship session.
class MentorshipSession {
  const MentorshipSession({
    required this.id,
    required this.topic,
    required this.mentorName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
  });

  final String id;
  final String topic;
  final String mentorName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final SessionStatus status;
}
