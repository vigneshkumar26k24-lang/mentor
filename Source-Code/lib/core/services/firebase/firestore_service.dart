import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';

/// Canonical Cloud Firestore collection paths used across Mentorio.
abstract final class FirestoreCollections {
  static const String users = 'users';
  static const String mentors = 'mentors';
  static const String sessions = 'sessions';
  static const String agendas = 'agendas';
  static const String bookingSlots = 'bookingSlots';
  static const String messages = 'messages';
  static const String fcmTokens = 'fcmTokens';
  static const String notifications = 'notifications';
  static const String tasks = 'tasks';
  static const String activities = 'activities';

  static String userTasks(String userId) => '$users/$userId/$tasks';
  static String userActivities(String userId) => '$users/$userId/$activities';
  static String userNotifications(String userId) =>
      '$users/$userId/$notifications';
  static String userFcmTokens(String userId) => '$users/$userId/$fcmTokens';
}

/// Connects Cloud Firestore with offline persistence enabled for Android & Web.
class FirestoreService {
  FirestoreService({
    required LoggerService logger,
    FirebaseFirestore? firestore,
  })  : _logger = logger,
        _firestoreOverride = firestore;

  final LoggerService _logger;
  final FirebaseFirestore? _firestoreOverride;
  bool _configured = false;

  FirebaseFirestore get instance =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  /// Applies default offline cache settings safely once after Firebase init.
  void configureSettings() {
    if (_configured) {
      return;
    }
    instance.settings = const Settings(persistenceEnabled: true);
    _configured = true;
    _logger.debug(
      'Cloud Firestore persistence settings applied.',
      tag: 'FirestoreService',
    );
  }

  Future<Result<Map<String, dynamic>?>> getDocument({
    required String collection,
    required String docId,
  }) async {
    try {
      final snapshot = await instance.collection(collection).doc(docId).get();
      if (!snapshot.exists) {
        return const Success<Map<String, dynamic>?>(null);
      }
      final data = snapshot.data();
      if (data == null) {
        return const Success<Map<String, dynamic>?>(null);
      }
      return Success<Map<String, dynamic>?>(<String, dynamic>{
        'id': snapshot.id,
        ...data,
      });
    } on FirebaseException catch (error, stackTrace) {
      return _mapError<Map<String, dynamic>?>(
        'getDocument($collection/$docId)',
        error,
        stackTrace,
      );
    }
  }

  Future<Result<void>> setDocument({
    required String collection,
    required String docId,
    required Map<String, dynamic> data,
    bool merge = true,
  }) async {
    try {
      await instance
          .collection(collection)
          .doc(docId)
          .set(data, SetOptions(merge: merge));
      return const Success<void>(null);
    } on FirebaseException catch (error, stackTrace) {
      return _mapError<void>(
        'setDocument($collection/$docId)',
        error,
        stackTrace,
      );
    }
  }

  Future<Result<void>> updateDocument({
    required String collection,
    required String docId,
    required Map<String, dynamic> data,
  }) async {
    try {
      await instance.collection(collection).doc(docId).update(data);
      return const Success<void>(null);
    } on FirebaseException catch (error, stackTrace) {
      return _mapError<void>(
        'updateDocument($collection/$docId)',
        error,
        stackTrace,
      );
    }
  }

  Future<Result<void>> deleteDocument({
    required String collection,
    required String docId,
  }) async {
    try {
      await instance.collection(collection).doc(docId).delete();
      return const Success<void>(null);
    } on FirebaseException catch (error, stackTrace) {
      return _mapError<void>(
        'deleteDocument($collection/$docId)',
        error,
        stackTrace,
      );
    }
  }

  Future<Result<List<Map<String, dynamic>>>> getCollection(
    String collection, {
    int? limit,
  }) async {
    try {
      Query<Map<String, dynamic>> query = instance.collection(collection);
      if (limit != null) {
        query = query.limit(limit);
      }
      final snapshot = await query.get();
      final items = snapshot.docs
          .map(
            (doc) => <String, dynamic>{
              'id': doc.id,
              ...doc.data(),
            },
          )
          .toList();
      return Success<List<Map<String, dynamic>>>(items);
    } on FirebaseException catch (error, stackTrace) {
      return _mapError<List<Map<String, dynamic>>>(
        'getCollection($collection)',
        error,
        stackTrace,
      );
    }
  }

  Stream<List<Map<String, dynamic>>> watchCollection(
    String collection, {
    String? whereField,
    Object? isEqualTo,
    int? limit,
  }) {
    Query<Map<String, dynamic>> query = instance.collection(collection);
    if (whereField != null && isEqualTo != null) {
      query = query.where(whereField, isEqualTo: isEqualTo);
    }
    if (limit != null) {
      query = query.limit(limit);
    }
    return query.snapshots().map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => <String, dynamic>{
                  'id': doc.id,
                  ...doc.data(),
                },
              )
              .toList(),
        );
  }

  ErrorResult<T> _mapError<T>(
    String operation,
    FirebaseException error,
    StackTrace stackTrace,
  ) {
    _logger.error(
      'Firestore $operation failed: ${error.code}',
      tag: 'FirestoreService',
      error: error,
      stackTrace: stackTrace,
    );
    return ErrorResult<T>(
      FirebaseFailure(
        message: error.message ?? 'Cloud Firestore operation failed.',
        code: error.code,
      ),
    );
  }
}
