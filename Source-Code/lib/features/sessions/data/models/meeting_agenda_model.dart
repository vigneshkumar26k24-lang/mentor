import 'package:mentorio/features/sessions/domain/entities/meeting_agenda.dart';

/// Data transfer model with JSON mapping for [MeetingAgenda].
class MeetingAgendaModel extends MeetingAgenda {
  const MeetingAgendaModel({
    required super.id,
    required super.sessionId,
    required super.ownerId,
    required super.title,
    required super.discussionTopics,
    required super.goals,
    required super.questions,
    required super.createdAt,
    required super.updatedAt,
    super.mentorId = '',
    super.mentorName = '',
    super.meetingDate,
    super.notes = '',
  });

  factory MeetingAgendaModel.fromEntity(MeetingAgenda agenda) {
    return MeetingAgendaModel(
      id: agenda.id,
      sessionId: agenda.sessionId,
      ownerId: agenda.ownerId,
      mentorId: agenda.mentorId,
      title: agenda.title,
      mentorName: agenda.mentorName,
      meetingDate: agenda.meetingDate,
      discussionTopics: List<String>.unmodifiable(agenda.discussionTopics),
      goals: List<String>.unmodifiable(agenda.goals),
      questions: List<String>.unmodifiable(agenda.questions),
      notes: agenda.notes,
      createdAt: agenda.createdAt,
      updatedAt: agenda.updatedAt,
    );
  }

  factory MeetingAgendaModel.fromJson(Map<String, dynamic> json) {
    final sessionId = json['sessionId'] as String? ?? json['id'] as String;
    final rawMeetingDate = json['meetingDate'];
    final meetingDate =
        rawMeetingDate is String ? DateTime.tryParse(rawMeetingDate) : null;

    final rawCreatedAt = json['createdAt'];
    final createdAt = rawCreatedAt is String
        ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    final rawUpdatedAt = json['updatedAt'];
    final updatedAt = rawUpdatedAt is String
        ? (DateTime.tryParse(rawUpdatedAt) ?? createdAt)
        : createdAt;

    return MeetingAgendaModel(
      id: json['id'] as String? ?? sessionId,
      sessionId: sessionId,
      ownerId: json['ownerId'] as String? ?? '',
      mentorId: json['mentorId'] as String? ?? '',
      title: json['title'] as String? ?? 'Meeting Agenda',
      mentorName: json['mentorName'] as String? ?? '',
      meetingDate: meetingDate,
      discussionTopics: _readStringList(json['discussionTopics']),
      goals: _readStringList(json['goals']),
      questions: _readStringList(json['questions']),
      notes: json['notes'] as String? ?? '',
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  static List<String> _readStringList(Object? value) {
    if (value is List) {
      return value
          .whereType<String>()
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'sessionId': sessionId,
      'ownerId': ownerId,
      if (mentorId.isNotEmpty) 'mentorId': mentorId,
      'title': title,
      if (mentorName.isNotEmpty) 'mentorName': mentorName,
      if (meetingDate != null) 'meetingDate': meetingDate!.toIso8601String(),
      'discussionTopics': discussionTopics,
      'goals': goals,
      'questions': questions,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
