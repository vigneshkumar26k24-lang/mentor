/// Domain entity representing a preparation agenda for a mentorship meeting.
class MeetingAgenda {
  const MeetingAgenda({
    required this.id,
    required this.sessionId,
    required this.ownerId,
    required this.title,
    required this.discussionTopics,
    required this.goals,
    required this.questions,
    required this.createdAt,
    required this.updatedAt,
    this.mentorId = '',
    this.mentorName = '',
    this.meetingDate,
    this.notes = '',
  });

  /// Matches [sessionId] so each meeting has a single canonical agenda record.
  final String id;
  final String sessionId;
  final String ownerId;
  final String mentorId;
  final String title;
  final String mentorName;
  final DateTime? meetingDate;
  final List<String> discussionTopics;
  final List<String> goals;
  final List<String> questions;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Total number of structured topics, goals, and questions on this agenda.
  int get itemCount =>
      discussionTopics.length + goals.length + questions.length;

  /// Whether the agenda has no structured items and no prep notes.
  bool get isEmpty => itemCount == 0 && notes.trim().isEmpty;

  MeetingAgenda copyWith({
    String? id,
    String? sessionId,
    String? ownerId,
    String? mentorId,
    String? title,
    String? mentorName,
    DateTime? meetingDate,
    List<String>? discussionTopics,
    List<String>? goals,
    List<String>? questions,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MeetingAgenda(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      ownerId: ownerId ?? this.ownerId,
      mentorId: mentorId ?? this.mentorId,
      title: title ?? this.title,
      mentorName: mentorName ?? this.mentorName,
      meetingDate: meetingDate ?? this.meetingDate,
      discussionTopics: discussionTopics ?? this.discussionTopics,
      goals: goals ?? this.goals,
      questions: questions ?? this.questions,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
