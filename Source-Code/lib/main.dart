import 'dart:async';

import 'package:flutter/material.dart';
import 'package:mentorio/app/app.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/config/app_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dependencies = AppDependencies.create(
    config: AppConfig.development(),
  );

  // Restore saved user preferences before rendering the first frame.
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
