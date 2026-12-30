import 'package:flutter/widgets.dart';
import 'package:mentorio/core/config/app_config.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_repository_impl.dart';
import 'package:mentorio/features/mentors/domain/repositories/mentor_repository.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/data/repositories/session_repository_impl.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';

/// Composition root wiring core services, repositories, use cases,
/// and presentation controllers together for clean dependency injection.
class AppDependencies {
  AppDependencies({
    required this.config,
    required this.logger,
    required this.storage,
    required this.mentorRepository,
    required this.sessionRepository,
    required this.getMentorsUseCase,
    required this.getSessionsUseCase,
    required this.themeController,
    required this.homeController,
    required this.mentorsController,
    required this.sessionsController,
  });

  factory AppDependencies.create({
    AppConfig? config,
    LoggerService? logger,
    StorageService? storage,
    MentorLocalDataSource? mentorDataSource,
    SessionLocalDataSource? sessionDataSource,
  }) {
    final resolvedConfig = config ?? AppConfig.development();
    final resolvedLogger =
        logger ?? AppLogger(enabled: resolvedConfig.enableLogging);
    final resolvedStorage = storage ?? InMemoryStorageService();

    final mentorRepository = MentorRepositoryImpl(
      localDataSource:
          mentorDataSource ?? const InMemoryMentorLocalDataSource(),
      logger: resolvedLogger,
    );
    final sessionRepository = SessionRepositoryImpl(
      localDataSource:
          sessionDataSource ?? const InMemorySessionLocalDataSource(),
      logger: resolvedLogger,
    );

    final getMentorsUseCase = GetMentorsUseCase(mentorRepository);
    final getSessionsUseCase = GetSessionsUseCase(sessionRepository);

    return AppDependencies(
      config: resolvedConfig,
      logger: resolvedLogger,
      storage: resolvedStorage,
      mentorRepository: mentorRepository,
      sessionRepository: sessionRepository,
      getMentorsUseCase: getMentorsUseCase,
      getSessionsUseCase: getSessionsUseCase,
      themeController: ThemeController(storage: resolvedStorage),
      homeController: HomeController(
        getMentorsUseCase: getMentorsUseCase,
        getSessionsUseCase: getSessionsUseCase,
      ),
      mentorsController: MentorsController(
        getMentorsUseCase: getMentorsUseCase,
      ),
      sessionsController: SessionsController(
        getSessionsUseCase: getSessionsUseCase,
      ),
    );
  }

  final AppConfig config;
  final LoggerService logger;
  final StorageService storage;
  final MentorRepository mentorRepository;
  final SessionRepository sessionRepository;
  final GetMentorsUseCase getMentorsUseCase;
  final GetSessionsUseCase getSessionsUseCase;
  final ThemeController themeController;
  final HomeController homeController;
  final MentorsController mentorsController;
  final SessionsController sessionsController;

  void dispose() {
    themeController.dispose();
    homeController.dispose();
    mentorsController.dispose();
    sessionsController.dispose();
  }
}

/// Exposes [AppDependencies] to the widget tree without global singletons.
class AppDependenciesScope extends InheritedWidget {
  const AppDependenciesScope({
    required this.dependencies,
    required super.child,
    super.key,
  });

  final AppDependencies dependencies;

  static AppDependencies of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppDependenciesScope>();
    assert(scope != null, 'AppDependenciesScope not found in widget tree.');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppDependenciesScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
