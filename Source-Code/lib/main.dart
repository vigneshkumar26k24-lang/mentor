import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mentorio/app/app.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Required by `table_calendar` and `intl` localized date formatting.
  await initializeDateFormatting();

  final dependencies = AppDependencies.create(
    config: AppConfig.development(),
  );

  // Safe bootstrap: logs a reminder until `flutterfire configure` is run.
  await dependencies.firebaseService.initialize();

  // Initializes Android local notifications & timezone DB (no-op on Web).
  await dependencies.notificationService.initialize();

  // Restore persisted user preferences before rendering the first frame.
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
