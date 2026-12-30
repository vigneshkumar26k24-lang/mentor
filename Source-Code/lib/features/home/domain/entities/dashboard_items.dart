/// Lifecycle status for mentorship follow-up tasks and action items.
enum TaskStatus {
  pending,
  inProgress,
  completed;

  String get label => switch (this) {
        TaskStatus.pending => 'Pending',
        TaskStatus.inProgress => 'In Progress',
        TaskStatus.completed => 'Completed',
      };

  static TaskStatus fromNameOrLegacy({
    Object? rawStatus,
    bool isCompletedFallback = false,
  }) {
    if (rawStatus is String) {
      final normalized = rawStatus.trim().toLowerCase();
      switch (normalized) {
        case 'completed':
        case 'done':
          return TaskStatus.completed;
        case 'inprogress':
        case 'in_progress':
        case 'in progress':
          return TaskStatus.inProgress;
        case 'pending':
        case 'todo':
          return TaskStatus.pending;
      }
    }
    return isCompletedFallback ? TaskStatus.completed : TaskStatus.pending;
  }
}

/// Priority levels supported for mentorship tasks.
enum TaskPriority {
  low,
  normal,
  high;

  String get label => switch (this) {
        TaskPriority.low => 'Low',
        TaskPriority.normal => 'Normal',
        TaskPriority.high => 'High',
      };

  static TaskPriority fromString(String value) {
    return switch (value.trim().toLowerCase()) {
      'high' => TaskPriority.high,
      'low' => TaskPriority.low,
      _ => TaskPriority.normal,
    };
  }
}

/// Domain entity representing an actionable follow-up task shared between a
/// mentee and mentor.
class MentorshipTask {
  const MentorshipTask({
    required this.id,
    required this.title,
    required this.dueDate,
    bool isCompleted = false,
    this.priority = 'normal',
    this.description = '',
    TaskStatus? status,
    this.sessionId = '',
    this.sessionTopic = '',
    this.mentorId = '',
    this.createdByRole = 'user',
    this.createdByName = '',
    this.updatedAt,
  })  : status = status ??
            (isCompleted ? TaskStatus.completed : TaskStatus.pending),
        isCompleted = status == TaskStatus.completed ||
            (status == null && isCompleted);

  factory MentorshipTask.fromJson(Map<String, dynamic> json) {
    final rawDue = json['dueDate'];
    final parsedDue = rawDue is String
        ? (DateTime.tryParse(rawDue) ?? DateTime.now())
        : DateTime.now();

    final legacyCompleted = json['isCompleted'] as bool? ?? false;
    final resolvedStatus = TaskStatus.fromNameOrLegacy(
      rawStatus: json['status'],
      isCompletedFallback: legacyCompleted,
    );

    final rawUpdatedAt = json['updatedAt'];
    final parsedUpdatedAt =
        rawUpdatedAt is String ? DateTime.tryParse(rawUpdatedAt) : null;

    return MentorshipTask(
      id: (json['id'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      dueDate: parsedDue,
      isCompleted: resolvedStatus == TaskStatus.completed,
      priority: (json['priority'] ?? 'normal') as String,
      description: (json['description'] ?? '') as String,
      status: resolvedStatus,
      sessionId: (json['sessionId'] ?? '') as String,
      sessionTopic: (json['sessionTopic'] ?? '') as String,
      mentorId: (json['mentorId'] ?? '') as String,
      createdByRole: (json['createdByRole'] ?? 'user') as String,
      createdByName: (json['createdByName'] ?? '') as String,
      updatedAt: parsedUpdatedAt,
    );
  }

  final String id;
  final String title;
  final DateTime dueDate;
  final bool isCompleted;
  final String priority;
  final String description;
  final TaskStatus status;
  final String sessionId;
  final String sessionTopic;
  final String mentorId;
  final String createdByRole;
  final String createdByName;
  final DateTime? updatedAt;

  TaskPriority get taskPriority => TaskPriority.fromString(priority);

  bool get isAssignedByMentor => createdByRole.toLowerCase() == 'mentor';

  /// Returns `true` when the deadline date has passed and the task is not done.
  bool isOverdue({DateTime? nowOverride}) {
    if (status == TaskStatus.completed) {
      return false;
    }
    final now = nowOverride ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final localDue = dueDate.toLocal();
    final dueDay = DateTime(localDue.year, localDue.month, localDue.day);
    return dueDay.isBefore(today);
  }

  MentorshipTask copyWith({
    String? id,
    String? title,
    DateTime? dueDate,
    bool? isCompleted,
    String? priority,
    String? description,
    TaskStatus? status,
    String? sessionId,
    String? sessionTopic,
    String? mentorId,
    String? createdByRole,
    String? createdByName,
    DateTime? updatedAt,
  }) {
    final nextStatus = status ??
        (isCompleted != null
            ? (isCompleted ? TaskStatus.completed : TaskStatus.pending)
            : this.status);

    return MentorshipTask(
      id: id ?? this.id,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: nextStatus == TaskStatus.completed,
      priority: priority ?? this.priority,
      description: description ?? this.description,
      status: nextStatus,
      sessionId: sessionId ?? this.sessionId,
      sessionTopic: sessionTopic ?? this.sessionTopic,
      mentorId: mentorId ?? this.mentorId,
      createdByRole: createdByRole ?? this.createdByRole,
      createdByName: createdByName ?? this.createdByName,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'title': title,
      'dueDate': dueDate.toUtc().toIso8601String(),
      'isCompleted': status == TaskStatus.completed,
      'status': status.name,
      'priority': priority,
      if (description.isNotEmpty) 'description': description,
      if (sessionId.isNotEmpty) 'sessionId': sessionId,
      if (sessionTopic.isNotEmpty) 'sessionTopic': sessionTopic,
      if (mentorId.isNotEmpty) 'mentorId': mentorId,
      'createdByRole': createdByRole,
      if (createdByName.isNotEmpty) 'createdByName': createdByName,
      if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
    };
  }
}

enum ActivityType {
  meeting,
  task,
  mentor,
  profile,
}

/// Domain entity representing a recent event in the user's activity feed.
class ActivityItem {
  const ActivityItem({
    required this.id,
    required this.title,
    required this.description,
    required this.timestamp,
    this.type = ActivityType.meeting,
  });

  factory ActivityItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['type'] as String? ?? 'meeting';
    final type = ActivityType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => ActivityType.meeting,
    );
    final rawTime = json['timestamp'];
    final timestamp = rawTime is String
        ? (DateTime.tryParse(rawTime) ?? DateTime.now())
        : DateTime.now();

    return ActivityItem(
      id: (json['id'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      timestamp: timestamp,
      type: type,
    );
  }

  final String id;
  final String title;
  final String description;
  final DateTime timestamp;
  final ActivityType type;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'title': title,
      'description': description,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'type': type.name,
    };
  }
}
