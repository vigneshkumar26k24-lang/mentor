/// Categories of mentorship notifications delivered via FCM and the in-app
/// Notification Centre.
enum AppNotificationType {
  bookingRequest,
  meetingApproved,
  meetingReminder,
  meetingCancelled,
  taskDeadline,
  general;

  String get label => switch (this) {
        AppNotificationType.bookingRequest => 'Booking Request',
        AppNotificationType.meetingApproved => 'Meeting Approved',
        AppNotificationType.meetingReminder => 'Reminder',
        AppNotificationType.meetingCancelled => 'Cancelled',
        AppNotificationType.taskDeadline => 'Task Deadline',
        AppNotificationType.general => 'Update',
      };

  String get shortLabel => switch (this) {
        AppNotificationType.bookingRequest => 'Bookings',
        AppNotificationType.meetingApproved => 'Approvals',
        AppNotificationType.meetingReminder => 'Reminders',
        AppNotificationType.meetingCancelled => 'Cancellations',
        AppNotificationType.taskDeadline => 'Deadlines',
        AppNotificationType.general => 'Updates',
      };

  /// Parses FCM `data.type` or Firestore strings into an [AppNotificationType].
  static AppNotificationType fromString(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    return switch (normalized) {
      'bookingrequest' ||
      'booking_request' ||
      'booking-request' ||
      'meeting_request' =>
        AppNotificationType.bookingRequest,
      'meetingapproved' ||
      'meeting_approved' ||
      'meeting-approved' ||
      'booking_approved' =>
        AppNotificationType.meetingApproved,
      'meetingreminder' ||
      'meeting_reminder' ||
      'meeting-reminder' ||
      'reminder' =>
        AppNotificationType.meetingReminder,
      'meetingcancelled' ||
      'meeting_cancelled' ||
      'meeting-cancelled' ||
      'meeting_canceled' ||
      'cancelled' =>
        AppNotificationType.meetingCancelled,
      'taskdeadline' ||
      'task_deadline' ||
      'task-deadline' ||
      'task_reminder' =>
        AppNotificationType.taskDeadline,
      _ => AppNotificationType.general,
    };
  }
}

/// Domain entity representing an in-app or push notification entry.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.isRead = false,
    this.relatedSessionId = '',
    this.relatedTaskId = '',
    this.route = '',
  });

  final String id;
  final String userId;
  final String title;
  final String body;
  final AppNotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String relatedSessionId;
  final String relatedTaskId;
  final String route;

  /// Resolves the best in-app route to navigate to when the notification is
  /// tapped.
  String get targetRoute {
    final explicit = route.trim();
    if (explicit.isNotEmpty) {
      return explicit;
    }
    if (relatedSessionId.isNotEmpty &&
        type != AppNotificationType.taskDeadline) {
      return '/sessions/${Uri.encodeComponent(relatedSessionId)}';
    }
    if (type == AppNotificationType.taskDeadline || relatedTaskId.isNotEmpty) {
      return relatedSessionId.isNotEmpty
          ? '/tasks?sessionId=${Uri.encodeQueryComponent(relatedSessionId)}'
          : '/tasks';
    }
    return '';
  }

  AppNotification copyWith({
    String? id,
    String? userId,
    String? title,
    String? body,
    AppNotificationType? type,
    DateTime? createdAt,
    bool? isRead,
    String? relatedSessionId,
    String? relatedTaskId,
    String? route,
  }) {
    return AppNotification(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      relatedSessionId: relatedSessionId ?? this.relatedSessionId,
      relatedTaskId: relatedTaskId ?? this.relatedTaskId,
      route: route ?? this.route,
    );
  }
}

/// Per-category notification preferences controlled by the user.
class NotificationPreferences {
  const NotificationPreferences({
    this.bookingRequests = true,
    this.meetingApprovals = true,
    this.meetingReminders = true,
    this.cancellations = true,
    this.taskDeadlines = true,
  });

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) {
    return NotificationPreferences(
      bookingRequests: json['bookingRequests'] as bool? ?? true,
      meetingApprovals: json['meetingApprovals'] as bool? ?? true,
      meetingReminders: json['meetingReminders'] as bool? ?? true,
      cancellations: json['cancellations'] as bool? ?? true,
      taskDeadlines: json['taskDeadlines'] as bool? ?? true,
    );
  }

  final bool bookingRequests;
  final bool meetingApprovals;
  final bool meetingReminders;
  final bool cancellations;
  final bool taskDeadlines;

  bool isEnabledFor(AppNotificationType type) {
    return switch (type) {
      AppNotificationType.bookingRequest => bookingRequests,
      AppNotificationType.meetingApproved => meetingApprovals,
      AppNotificationType.meetingReminder => meetingReminders,
      AppNotificationType.meetingCancelled => cancellations,
      AppNotificationType.taskDeadline => taskDeadlines,
      AppNotificationType.general => true,
    };
  }

  NotificationPreferences copyWith({
    bool? bookingRequests,
    bool? meetingApprovals,
    bool? meetingReminders,
    bool? cancellations,
    bool? taskDeadlines,
  }) {
    return NotificationPreferences(
      bookingRequests: bookingRequests ?? this.bookingRequests,
      meetingApprovals: meetingApprovals ?? this.meetingApprovals,
      meetingReminders: meetingReminders ?? this.meetingReminders,
      cancellations: cancellations ?? this.cancellations,
      taskDeadlines: taskDeadlines ?? this.taskDeadlines,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'bookingRequests': bookingRequests,
      'meetingApprovals': meetingApprovals,
      'meetingReminders': meetingReminders,
      'cancellations': cancellations,
      'taskDeadlines': taskDeadlines,
    };
  }
}
