import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';

/// Data transfer model with JSON & FCM [RemoteMessage] mapping for
/// [AppNotification].
class AppNotificationModel extends AppNotification {
  const AppNotificationModel({
    required super.id,
    required super.userId,
    required super.title,
    required super.body,
    required super.type,
    required super.createdAt,
    super.isRead = false,
    super.relatedSessionId = '',
    super.relatedTaskId = '',
    super.route = '',
  });

  factory AppNotificationModel.fromEntity(AppNotification notification) {
    return AppNotificationModel(
      id: notification.id,
      userId: notification.userId,
      title: notification.title,
      body: notification.body,
      type: notification.type,
      createdAt: notification.createdAt,
      isRead: notification.isRead,
      relatedSessionId: notification.relatedSessionId,
      relatedTaskId: notification.relatedTaskId,
      route: notification.route,
    );
  }

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['createdAt'];
    final createdAt = rawCreatedAt is String
        ? (DateTime.tryParse(rawCreatedAt) ?? DateTime.now().toUtc())
        : DateTime.now().toUtc();

    return AppNotificationModel(
      id: (json['id'] ?? '') as String,
      userId: (json['userId'] ?? '') as String,
      title: (json['title'] ?? 'Notification') as String,
      body: (json['body'] ?? '') as String,
      type: AppNotificationType.fromString(json['type'] as String?),
      createdAt: createdAt,
      isRead: json['isRead'] as bool? ?? false,
      relatedSessionId: (json['relatedSessionId'] ?? '') as String,
      relatedTaskId: (json['relatedTaskId'] ?? '') as String,
      route: (json['route'] ?? '') as String,
    );
  }

  /// Converts an incoming Firebase Cloud Messaging payload into an
  /// [AppNotificationModel] for display and persistence in the Notification Centre.
  factory AppNotificationModel.fromRemoteMessage(
    RemoteMessage message, {
    required String userId,
  }) {
    final data = message.data;
    final type = AppNotificationType.fromString(data['type']?.toString());
    final title = message.notification?.title ??
        data['title']?.toString() ??
        type.label;
    final body = message.notification?.body ?? data['body']?.toString() ?? '';
    final id = (message.messageId?.isNotEmpty ?? false)
        ? message.messageId!
        : 'fcm-${DateTime.now().millisecondsSinceEpoch}';

    return AppNotificationModel(
      id: id,
      userId: userId,
      title: title,
      body: body,
      type: type,
      createdAt: (message.sentTime ?? DateTime.now()).toUtc(),
      isRead: false,
      relatedSessionId: data['sessionId']?.toString() ?? '',
      relatedTaskId: data['taskId']?.toString() ?? '',
      route: data['route']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'type': type.name,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'isRead': isRead,
      if (relatedSessionId.isNotEmpty) 'relatedSessionId': relatedSessionId,
      if (relatedTaskId.isNotEmpty) 'relatedTaskId': relatedTaskId,
      if (route.isNotEmpty) 'route': route,
    };
  }
}
