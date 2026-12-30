import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mentorio/app/app.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/config/app_config.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Required by `table_calendar` and `intl` localized date formatting.
  await initializeDateFormatting();

  final config = AppConfig.development();
  final logger = AppLogger(enabled: config.enableLogging);
  final firebaseService = FirebaseService(logger: logger);

  // Connects Firebase Core, Auth, Firestore, Storage, and FCM when configured
  // via `flutterfire configure` or `--dart-define`.
  final firebaseReady = await firebaseService.initialize(
    options: DefaultFirebaseOptions.currentPlatformOrNull,
    webVapidKey: DefaultFirebaseOptions.webVapidKey.isNotEmpty
        ? DefaultFirebaseOptions.webVapidKey
        : null,
    onForegroundMessage: (message) {
      logger.info(
        'FCM foreground message: ${message.notification?.title ?? message.messageId}',
        tag: 'FCM',
      );
    },
    onMessageOpenedApp: (message) {
      logger.info(
        'FCM notification opened app: ${message.messageId}',
        tag: 'FCM',
      );
    },
  );

  final dependencies = AppDependencies.create(
    config: config,
    logger: logger,
    firebaseService: firebaseService,
    useFirestore: firebaseReady,
  );

  // Initializes Android local notifications & timezone DB (no-op on Web).
  await dependencies.notificationService.initialize();

  // Restore persisted user preferences, onboarding status, and role before first frame.
  await dependencies.onboardingController.loadStatus();
  await dependencies.roleController.loadRole();
  await dependencies.authController.initialize();
  await dependencies.themeController.loadThemeMode();

  runZonedGuarded(
    () {
      runApp(MentorioApp(dependencies: dependencies));
    },
    (error, stackTrace) {
      dependencies.logger.error(
        'Uncaught application error',
        tag: 'Main',
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}
