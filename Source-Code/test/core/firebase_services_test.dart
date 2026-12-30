import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/firebase/firebase_auth_service.dart';
import 'package:mentorio/core/services/firebase/firebase_storage_service.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/firebase_options.dart';

void main() {
  group('Firebase integration helpers', () {
    test('DefaultFirebaseOptions reports unconfigured without dart-defines', () {
      expect(DefaultFirebaseOptions.isConfigured, isFalse);
      expect(DefaultFirebaseOptions.currentPlatformOrNull, isNull);
    });

    test('FirebaseService safely skips initialization when options are null',
        () async {
      final service = FirebaseService(logger: const AppLogger(enabled: false));
      final initialized = await service.initialize();
      expect(initialized, isFalse);
      expect(service.isInitialized, isFalse);
    });

    test('StoragePaths matches Firebase Storage security rules layout', () {
      expect(
        StoragePaths.avatar('user-123', 'avatar.png'),
        'avatars/user-123/avatar.png',
      );
      expect(
        StoragePaths.sessionAttachment('sess-9', 'notes.pdf'),
        'sessions/sess-9/attachments/notes.pdf',
      );
    });

    test('FirestoreCollections exposes canonical names', () {
      expect(FirestoreCollections.users, 'users');
      expect(FirestoreCollections.mentors, 'mentors');
      expect(FirestoreCollections.sessions, 'sessions');
      expect(FirestoreCollections.agendas, 'agendas');
      expect(FirestoreCollections.bookingSlots, 'bookingSlots');
      expect(FirestoreCollections.fcmTokens, 'fcmTokens');
      expect(FirestoreCollections.notifications, 'notifications');
    });

    test('FirebaseAuthService maps common error codes cleanly', () {
      expect(
        FirebaseAuthService.mapAuthErrorCode('invalid-credential'),
        'Invalid email or password.',
      );
      expect(
        FirebaseAuthService.mapAuthErrorCode('email-already-in-use'),
        'An account already exists for that email.',
      );
      expect(
        FirebaseAuthService.mapAuthErrorCode('weak-password'),
        contains('stronger password'),
      );
      expect(
        FirebaseAuthService.mapAuthErrorCode('operation-not-allowed'),
        contains('not enabled'),
      );
      expect(
        FirebaseAuthService.mapAuthErrorCode('too-many-requests'),
        contains('Too many'),
      );
      expect(
        FirebaseAuthService.mapAuthErrorCode('network-request-failed'),
        contains('Network error'),
      );
      expect(
        FirebaseAuthService.mapAuthErrorCode('admin-access-denied'),
        contains('administrator access'),
      );
    });
  });
}
