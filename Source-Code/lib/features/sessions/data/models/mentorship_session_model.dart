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
    super.notes = '',
    super.meetingLink = '',
    super.cancellationReason = '',
    super.slotIds = const <String>[],
    super.createdAt,
    super.updatedAt,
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
      notes: session.notes,
      meetingLink: session.meetingLink,
      cancellationReason: session.cancellationReason,
      slotIds: session.slotIds,
      createdAt: session.createdAt,
      updatedAt: session.updatedAt,
    );
  }

  factory MentorshipSessionModel.fromJson(Map<String, dynamic> json) {
    final statusName = (json['status'] as String? ?? 'upcoming').trim();
    final status = switch (statusName.toLowerCase()) {
      'pending' || 'requested' => SessionStatus.requested,
      'completed' => SessionStatus.completed,
      'cancelled' || 'canceled' => SessionStatus.cancelled,
      _ => SessionStatus.upcoming,
    };

    final rawSlotIds = json['slotIds'];
    final slotIds = rawSlotIds is List
        ? rawSlotIds.whereType<String>().toList()
        : const <String>[];

    final rawCreatedAt = json['createdAt'];
    final createdAt =
        rawCreatedAt is String ? DateTime.tryParse(rawCreatedAt) : null;

    final rawUpdatedAt = json['updatedAt'];
    final updatedAt =
        rawUpdatedAt is String ? DateTime.tryParse(rawUpdatedAt) : null;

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
      notes: json['notes'] as String? ?? '',
      meetingLink: json['meetingLink'] as String? ?? '',
      cancellationReason: json['cancellationReason'] as String? ?? '',
      slotIds: slotIds,
      createdAt: createdAt,
      updatedAt: updatedAt,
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
      if (notes.isNotEmpty) 'notes': notes,
      if (meetingLink.isNotEmpty) 'meetingLink': meetingLink,
      if (cancellationReason.isNotEmpty)
        'cancellationReason': cancellationReason,
      if (slotIds.isNotEmpty) 'slotIds': slotIds,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }
}
