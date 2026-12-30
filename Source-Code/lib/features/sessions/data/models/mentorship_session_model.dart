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
    super.mentorId = '',
    super.menteeId = '',
    super.purpose = '',
    super.slotIds = const <String>[],
    super.createdAt,
  });

  factory MentorshipSessionModel.fromEntity(MentorshipSession session) {
    return MentorshipSessionModel(
      id: session.id,
      topic: session.topic,
      mentorName: session.mentorName,
      scheduledAt: session.scheduledAt,
      durationMinutes: session.durationMinutes,
      status: session.status,
      mentorId: session.mentorId,
      menteeId: session.menteeId,
      purpose: session.purpose,
      slotIds: session.slotIds,
      createdAt: session.createdAt,
    );
  }

  factory MentorshipSessionModel.fromJson(Map<String, dynamic> json) {
    final statusName = json['status'] as String? ?? 'upcoming';
    final status = SessionStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => SessionStatus.upcoming,
    );

    final rawSlotIds = json['slotIds'];
    final slotIds = rawSlotIds is List
        ? rawSlotIds.whereType<String>().toList()
        : const <String>[];

    final rawCreatedAt = json['createdAt'];
    final createdAt =
        rawCreatedAt is String ? DateTime.tryParse(rawCreatedAt) : null;

    return MentorshipSessionModel(
      id: json['id'] as String,
      topic: json['topic'] as String,
      mentorName: json['mentorName'] as String,
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      durationMinutes: json['durationMinutes'] as int,
      status: status,
      mentorId: json['mentorId'] as String? ?? '',
      menteeId: json['menteeId'] as String? ?? '',
      purpose: json['purpose'] as String? ?? '',
      slotIds: slotIds,
      createdAt: createdAt,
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
      if (mentorId.isNotEmpty) 'mentorId': mentorId,
      if (menteeId.isNotEmpty) 'menteeId': menteeId,
      if (purpose.isNotEmpty) 'purpose': purpose,
      if (slotIds.isNotEmpty) 'slotIds': slotIds,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }
}
