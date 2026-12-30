import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:mentorio/core/errors/failures.dart';
import 'package:mentorio/core/errors/result.dart';
import 'package:mentorio/core/services/logger_service.dart';

/// Standardized Firebase Storage object paths matching `storage.rules`.
abstract final class StoragePaths {
  static String avatar(String userId, String fileName) =>
      'avatars/$userId/$fileName';

  static String sessionAttachment(String sessionId, String fileName) =>
      'sessions/$sessionId/attachments/$fileName';
}

/// Cross-platform Firebase Storage service (byte-based for Android & Web).
class FirebaseStorageService {
  FirebaseStorageService({
    required LoggerService logger,
    FirebaseStorage? storage,
  })  : _logger = logger,
        _storageOverride = storage;

  final LoggerService _logger;
  final FirebaseStorage? _storageOverride;

  FirebaseStorage get _storage => _storageOverride ?? FirebaseStorage.instance;

  /// Uploads raw [bytes] to [path] and returns the public download URL.
  Future<Result<String>> uploadBytes({
    required String path,
    required Uint8List bytes,
    String? contentType,
    void Function(double progress)? onProgress,
  }) async {
    try {
      final ref = _storage.ref(path);
      final metadata =
          contentType != null ? SettableMetadata(contentType: contentType) : null;
      final task = ref.putData(bytes, metadata);

      final subscription = onProgress != null
          ? task.snapshotEvents.listen((snapshot) {
              if (snapshot.totalBytes > 0) {
                onProgress(snapshot.bytesTransferred / snapshot.totalBytes);
              }
            })
          : null;

      try {
        await task;
      } finally {
        await subscription?.cancel();
      }

      final downloadUrl = await ref.getDownloadURL();
      return Success<String>(downloadUrl);
    } on FirebaseException catch (error, stackTrace) {
      _logger.error(
        'Storage upload failed at $path (${error.code})',
        tag: 'FirebaseStorageService',
        error: error,
        stackTrace: stackTrace,
      );
      return ErrorResult<String>(
        FirebaseFailure(
          message: error.message ?? 'File upload failed.',
          code: error.code,
        ),
      );
    }
  }

  Future<Result<String>> getDownloadUrl(String path) async {
    try {
      final url = await _storage.ref(path).getDownloadURL();
      return Success<String>(url);
    } on FirebaseException catch (error, stackTrace) {
      _logger.error(
        'Storage getDownloadUrl failed at $path (${error.code})',
        tag: 'FirebaseStorageService',
        error: error,
        stackTrace: stackTrace,
      );
      return ErrorResult<String>(
        FirebaseFailure(
          message: error.message ?? 'Unable to resolve file URL.',
          code: error.code,
        ),
      );
    }
  }

  Future<Result<void>> deleteFile(String path) async {
    try {
      await _storage.ref(path).delete();
      return const Success<void>(null);
    } on FirebaseException catch (error, stackTrace) {
      _logger.error(
        'Storage delete failed at $path (${error.code})',
        tag: 'FirebaseStorageService',
        error: error,
        stackTrace: stackTrace,
      );
      return ErrorResult<void>(
        FirebaseFailure(
          message: error.message ?? 'Unable to delete file.',
          code: error.code,
        ),
      );
    }
  }
}
