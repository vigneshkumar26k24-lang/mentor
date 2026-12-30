enum SessionStatus {
  requested,
  upcoming,
  completed,
  cancelled,
}

/// Domain entity representing a mentorship session or meeting request.
class MentorshipSession {
  const MentorshipSession({
    required this.id,
    required this.topic,
    required this.mentorName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
    this.mentorId = '',
    this.menteeId = '',
    this.purpose = '',
    this.slotIds = const <String>[],
    this.createdAt,
  });

  final String id;
  final String topic;
  final String mentorName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final SessionStatus status;
  final String mentorId;
  final String menteeId;
  final String purpose;
  final List<String> slotIds;
  final DateTime? createdAt;

  /// End timestamp derived from [scheduledAt] and [durationMinutes].
  DateTime get endsAt => scheduledAt.add(Duration(minutes: durationMinutes));

  /// Whether this session still holds an active reservation on the mentor's schedule.
  bool get blocksAvailability =>
      status == SessionStatus.requested || status == SessionStatus.upcoming;

  MentorshipSession copyWith({
    String? id,
    String? topic,
    String? mentorName,
    DateTime? scheduledAt,
    int? durationMinutes,
    SessionStatus? status,
    String? mentorId,
    String? menteeId,
    String? purpose,
    List<String>? slotIds,
    DateTime? createdAt,
  }) {
    return MentorshipSession(
      id: id ?? this.id,
      topic: topic ?? this.topic,
      mentorName: mentorName ?? this.mentorName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      status: status ?? this.status,
      mentorId: mentorId ?? this.mentorId,
      menteeId: menteeId ?? this.menteeId,
      purpose: purpose ?? this.purpose,
      slotIds: slotIds ?? this.slotIds,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
