import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/routing/app_router.dart';
import 'package:mentorio/core/routing/app_routes.dart';
import 'package:mentorio/core/theme/app_theme.dart';

/// Root widget configuring Material 3 theming, localization, and routing.
class MentorioApp extends StatelessWidget {
  const MentorioApp({
    required this.dependencies,
    super.key,
  });

  final AppDependencies dependencies;

  @override
  Widget build(BuildContext context) {
    return AppDependenciesScope(
      dependencies: dependencies,
      child: ListenableBuilder(
        listenable: dependencies.themeController,
        builder: (context, _) {
          return MaterialApp(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: dependencies.themeController.themeMode,
            initialRoute: AppRoutes.home,
            onGenerateRoute: AppRouter.onGenerateRoute,
            supportedLocales: const <Locale>[
              Locale('en', 'US'),
            ],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
          );
        },
      ),
    );
  }
}
