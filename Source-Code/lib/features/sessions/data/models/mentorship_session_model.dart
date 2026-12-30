import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

/// Data transfer model with JSON mapping for [MentorshipSession].
class MentorshipSessionModel extends MentorshipSession {
  const MentorshipSessionModel({
    required super.id,
    required super.topic,
    required super.mentorName,
    required super.scheduledAt,
    required super.durationMinutes,
    required super.status,
  });

  factory MentorshipSessionModel.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'upcoming';
    final status = SessionStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => SessionStatus.upcoming,
    );

    return MentorshipSessionModel(
      id: json['id'] as String,
      topic: json['topic'] as String,
      mentorName: json['mentorName'] as String,
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      durationMinutes: json['durationMinutes'] as int,
      status: status,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'topic': topic,
      'mentorName': mentorName,
      'scheduledAt': scheduledAt.toIso8601String(),
      'durationMinutes': durationMinutes,
      'status': status.name,
    };
  }
}
