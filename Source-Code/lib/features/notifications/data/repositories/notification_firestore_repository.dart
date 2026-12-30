import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/features/notifications/data/models/app_notification_model.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/domain/repositories/notification_repository.dart';

/// Cloud Firestore implementation of [NotificationRepository] storing
/// notification centre items under `/users/{userId}/notifications` and device
/// push tokens under `/users/{userId}/fcmTokens`.
class NotificationFirestoreRepository implements NotificationRepository {
  const NotificationFirestoreRepository({
    required this.firestoreService,
  });

  final FirestoreService firestoreService;

  @override
  Future<Result<List<AppNotification>>> getNotifications({
    required String userId,
  }) async {
    final result = await firestoreService.getCollection(
      FirestoreCollections.userNotifications(userId),
      limit: 100,
    );

    return result.fold(
      onSuccess: (docs) {
        final items = docs
            .map(_normalizeDates)
            .map(AppNotificationModel.fromJson)
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return Success<List<AppNotification>>(items);
      },
      onFailure: ErrorResult<List<AppNotification>>.new,
    );
  }

  @override
  Stream<List<AppNotification>> watchNotifications({required String userId}) {
    return firestoreService
        .watchCollection(
          FirestoreCollections.userNotifications(userId),
          limit: 100,
        )
        .map((docs) {
          final items = docs
              .map(_normalizeDates)
              .map(AppNotificationModel.fromJson)
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return items;
        });
  }

  @override
  Future<Result<AppNotification>> createNotification(
    AppNotification notification,
  ) async {
    final collection =
        FirestoreCollections.userNotifications(notification.userId);
    final docId = notification.id.trim().isEmpty
        ? firestoreService.instance.collection(collection).doc().id
        : notification.id.trim();

    final model = AppNotificationModel.fromEntity(
      notification.copyWith(id: docId),
    );

    final result = await firestoreService.setDocument(
      collection: collection,
      docId: docId,
      data: model.toJson(),
      merge: true,
    );

    return result.fold(
      onSuccess: (_) => Success<AppNotification>(model),
      onFailure: ErrorResult<AppNotification>.new,
    );
  }

  @override
  Future<Result<void>> markAsRead({
    required String userId,
    required String notificationId,
  }) {
    return firestoreService.updateDocument(
      collection: FirestoreCollections.userNotifications(userId),
      docId: notificationId,
      data: const <String, dynamic>{'isRead': true},
    );
  }

  @override
  Future<Result<void>> markAllAsRead({required String userId}) async {
    try {
      final col = firestoreService.instance
          .collection(FirestoreCollections.userNotifications(userId));
      final unread = await col.where('isRead', isEqualTo: false).get();
      if (unread.docs.isEmpty) {
        return const Success<void>(null);
      }

      final batch = firestoreService.instance.batch();
      for (final doc in unread.docs) {
        batch.update(doc.reference, const <String, dynamic>{'isRead': true});
      }
      await batch.commit();
      return const Success<void>(null);
    } on FirebaseException catch (error) {
      return ErrorResult<void>(
        FirebaseFailure(
          message: error.message ?? 'Unable to mark notifications as read.',
          code: error.code,
        ),
      );
    } on Object {
      return const ErrorResult<void>(UnexpectedFailure());
    }
  }

  @override
  Future<Result<void>> deleteNotification({
    required String userId,
    required String notificationId,
  }) {
    return firestoreService.deleteDocument(
      collection: FirestoreCollections.userNotifications(userId),
      docId: notificationId,
    );
  }

  @override
  Future<Result<void>> saveFcmToken({
    required String userId,
    required String token,
    required String platform,
  }) {
    final trimmed = token.trim();
    if (trimmed.isEmpty) {
      return Future<Result<void>>.value(const Success<void>(null));
    }
    // Hash/sanitize token into a safe Firestore document ID (tokens can include ':').
    final docId = trimmed.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return firestoreService.setDocument(
      collection: FirestoreCollections.userFcmTokens(userId),
      docId: docId.length > 120 ? docId.substring(0, 120) : docId,
      data: <String, dynamic>{
        'token': trimmed,
        'platform': platform,
        'updatedAt': DateTime.now().toUtc().toIso8601String(),
      },
      merge: true,
    );
  }

  Map<String, dynamic> _normalizeDates(Map<String, dynamic> doc) {
    final normalized = Map<String, dynamic>.from(doc);
    final createdAt = normalized['createdAt'];
    if (createdAt is Timestamp) {
      normalized['createdAt'] = createdAt.toDate().toIso8601String();
    }
    return normalized;
  }
}
