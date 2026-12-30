/// Domain entity representing an actionable task on the user's dashboard.
class MentorshipTask {
  const MentorshipTask({
    required this.id,
    required this.title,
    required this.dueDate,
    this.isCompleted = false,
    this.priority = 'normal',
  });

  final String id;
  final String title;
  final DateTime dueDate;
  final bool isCompleted;
  final String priority;

  MentorshipTask copyWith({
    String? id,
    String? title,
    DateTime? dueDate,
    bool? isCompleted,
    String? priority,
  }) {
    return MentorshipTask(
      id: id ?? this.id,
      title: title ?? this.title,
      dueDate: dueDate ?? this.dueDate,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
    );
  }

  factory MentorshipTask.fromJson(Map<String, dynamic> json) {
    final rawDue = json['dueDate'];
    final parsedDue = rawDue is String
        ? (DateTime.tryParse(rawDue) ?? DateTime.now())
        : DateTime.now();
    return MentorshipTask(
      id: (json['id'] ?? '') as String,
      title: (json['title'] ?? '') as String,
      dueDate: parsedDue,
      isCompleted: json['isCompleted'] as bool? ?? false,
      priority: (json['priority'] ?? 'normal') as String,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'title': title,
      'dueDate': dueDate.toUtc().toIso8601String(),
      'isCompleted': isCompleted,
      'priority': priority,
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

  final String id;
  final String title;
  final String description;
  final DateTime timestamp;
  final ActivityType type;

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

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'title': title,
      'description': description,
      'timestamp': timestamp.toUtc().toIso8601String(),
      'type': type.name,
    };
  }
}
