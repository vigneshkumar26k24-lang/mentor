import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:mentorio/app/app_dependencies.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/routing/app_router.dart';
import 'package:mentorio/core/services/firebase/firebase_auth_service.dart';
import 'package:mentorio/core/services/firebase/firebase_messaging_service.dart';
import 'package:mentorio/core/services/firebase/firebase_storage_service.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/theme/app_theme.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:mentorio/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:mentorio/features/profile/presentation/controllers/profile_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/booking_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';
import 'package:mentorio/features/tasks/presentation/controllers/tasks_controller.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

/// Root widget configuring `MultiProvider`, Firebase services, `go_router`,
/// Material 3 theming, and localization delegates.
class MentorioApp extends StatefulWidget {
  const MentorioApp({
    required this.dependencies,
    this.initialLocation,
    super.key,
  });

  final AppDependencies dependencies;
  final String? initialLocation;

  @override
  State<MentorioApp> createState() => _MentorioAppState();
}

class _MentorioAppState extends State<MentorioApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = AppRouter.createRouter(
      roleController: widget.dependencies.roleController,
      authController: widget.dependencies.authController,
      initialLocation: widget.initialLocation,
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dependencies = widget.dependencies;
    final firebase = dependencies.firebaseService;

    return MultiProvider(
      providers: <SingleChildWidget>[
        Provider<AppDependencies>.value(value: dependencies),
        Provider<FirebaseService>.value(value: firebase),
        Provider<FirebaseAuthService>.value(value: firebase.auth),
        Provider<FirestoreService>.value(value: firebase.firestore),
        Provider<FirebaseStorageService>.value(value: firebase.storage),
        Provider<FirebaseMessagingService>.value(value: firebase.messaging),
        ChangeNotifierProvider<UserRoleController>.value(
          value: dependencies.roleController,
        ),
        ChangeNotifierProvider<AuthController>.value(
          value: dependencies.authController,
        ),
        ChangeNotifierProvider<OnboardingController>.value(
          value: dependencies.onboardingController,
        ),
        ChangeNotifierProvider<ProfileController>.value(
          value: dependencies.profileController,
        ),
        ChangeNotifierProvider<ThemeController>.value(
          value: dependencies.themeController,
        ),
        ChangeNotifierProvider<HomeController>.value(
          value: dependencies.homeController,
        ),
        ChangeNotifierProvider<MentorsController>.value(
          value: dependencies.mentorsController,
        ),
        ChangeNotifierProvider<SessionsController>.value(
          value: dependencies.sessionsController,
        ),
        ChangeNotifierProvider<BookingController>.value(
          value: dependencies.bookingController,
        ),
        ChangeNotifierProvider<AgendaController>.value(
          value: dependencies.agendaController,
        ),
        ChangeNotifierProvider<TasksController>.value(
          value: dependencies.tasksController,
        ),
        ChangeNotifierProvider<NotificationsController>.value(
          value: dependencies.notificationsController,
        ),
        ChangeNotifierProvider<AdminController>.value(
          value: dependencies.adminController,
        ),
      ],
      child: Consumer<ThemeController>(
        builder: (context, themeController, _) {
          return MaterialApp.router(
            title: AppConstants.appName,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeController.themeMode,
            routerConfig: _router,
            builder: (context, child) {
              final mediaQuery = MediaQuery.of(context);
              final systemScale = mediaQuery.textScaler.scale(1.0);
              final combinedScale = (systemScale * themeController.textScale.factor)
                  .clamp(0.9, 1.8);
              return MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: TextScaler.linear(combinedScale),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            supportedLocales: const <Locale>[
              Locale('en', 'US'),
            ],
            localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
              FormBuilderLocalizations.delegate,
            ],
          );
        },
      ),
    );
  }
}
