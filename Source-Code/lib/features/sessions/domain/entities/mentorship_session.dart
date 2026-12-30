enum SessionStatus {
  requested,
  upcoming,
  completed,
  cancelled;

  /// Human-readable status label used consistently across session & history views.
  String get label => switch (this) {
        SessionStatus.requested => 'Pending',
        SessionStatus.upcoming => 'Upcoming',
        SessionStatus.completed => 'Completed',
        SessionStatus.cancelled => 'Cancelled',
      };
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
    this.notes = '',
    this.meetingLink = '',
    this.cancellationReason = '',
    this.slotIds = const <String>[],
    this.createdAt,
    this.updatedAt,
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
  final String notes;
  final String meetingLink;
  final String cancellationReason;
  final List<String> slotIds;
  final DateTime? createdAt;
  final DateTime? updatedAt;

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
    String? notes,
    String? meetingLink,
    String? cancellationReason,
    List<String>? slotIds,
    DateTime? createdAt,
    DateTime? updatedAt,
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
      notes: notes ?? this.notes,
      meetingLink: meetingLink ?? this.meetingLink,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      slotIds: slotIds ?? this.slotIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
