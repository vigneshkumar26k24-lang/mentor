// Template matching `flutterfire configure` output for Mentorio.
//
// Replace this file by running inside `Source-Code/`:
//   flutterfire configure --platforms=android,web
//
// Or supply values at build/run time via `--dart-define`:
//   FIREBASE_API_KEY, FIREBASE_PROJECT_ID, FIREBASE_MESSAGING_SENDER_ID,
//   FIREBASE_STORAGE_BUCKET, FIREBASE_AUTH_DOMAIN,
//   FIREBASE_ANDROID_APP_ID, FIREBASE_WEB_APP_ID, FIREBASE_MEASUREMENT_ID.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;

/// Platform-specific [FirebaseOptions] for Android and Web.
class DefaultFirebaseOptions {
  DefaultFirebaseOptions._();

  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const String _messagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String _storageBucket =
      String.fromEnvironment('FIREBASE_STORAGE_BUCKET');
  static const String _authDomain =
      String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  static const String _androidAppId =
      String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  static const String _webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const String _measurementId =
      String.fromEnvironment('FIREBASE_MEASUREMENT_ID');

  /// Web Push VAPID public key used by Firebase Cloud Messaging on Web.
  static const String webVapidKey =
      String.fromEnvironment('FIREBASE_WEB_VAPID_KEY');

  /// Returns `true` when real credentials have been supplied for the active
  /// platform via `flutterfire configure` or `--dart-define`.
  static bool get isConfigured {
    if (_apiKey.isEmpty || _projectId.isEmpty || _messagingSenderId.isEmpty) {
      return false;
    }
    if (kIsWeb) {
      return _webAppId.isNotEmpty;
    }
    return defaultTargetPlatform == TargetPlatform.android &&
        _androidAppId.isNotEmpty;
  }

  /// Active platform options, or `null` if not configured yet.
  static FirebaseOptions? get currentPlatformOrNull =>
      isConfigured ? currentPlatform : null;

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are configured only for Android and Web. '
          'Run `flutterfire configure` to add additional platforms.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: _apiKey,
    appId: _webAppId,
    messagingSenderId: _messagingSenderId,
    projectId: _projectId,
    authDomain: _authDomain,
    storageBucket: _storageBucket,
    measurementId: _measurementId,
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: _apiKey,
    appId: _androidAppId,
    messagingSenderId: _messagingSenderId,
    projectId: _projectId,
    storageBucket: _storageBucket,
  );
}
