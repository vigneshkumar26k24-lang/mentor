import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_config.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/notification_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_firestore_repository.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_repository_impl.dart';
import 'package:mentorio/features/mentors/domain/repositories/mentor_repository.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:mentorio/features/profile/presentation/controllers/profile_controller.dart';
import 'package:mentorio/features/sessions/data/datasources/agenda_local_datasource.dart';
import 'package:mentorio/features/sessions/data/datasources/session_local_datasource.dart';
import 'package:mentorio/features/sessions/data/repositories/agenda_firestore_repository.dart';
import 'package:mentorio/features/sessions/data/repositories/agenda_repository_impl.dart';
import 'package:mentorio/features/sessions/data/repositories/session_firestore_repository.dart';
import 'package:mentorio/features/sessions/data/repositories/session_repository_impl.dart';
import 'package:mentorio/features/sessions/domain/repositories/agenda_repository.dart';
import 'package:mentorio/features/sessions/domain/repositories/session_repository.dart';
import 'package:mentorio/features/sessions/domain/usecases/book_meeting_usecase.dart';
import 'package:mentorio/features/sessions/domain/usecases/get_sessions_usecase.dart';
import 'package:mentorio/features/sessions/domain/usecases/save_agenda_usecase.dart';
import 'package:mentorio/features/sessions/presentation/controllers/agenda_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/booking_controller.dart';
import 'package:mentorio/features/sessions/presentation/controllers/sessions_controller.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';

/// Composition root wiring core services, Firebase repositories (with local
/// fallback before Firebase is configured), use cases, and controllers.
class AppDependencies {
  AppDependencies({
    required this.config,
    required this.logger,
    required this.storage,
    required this.firebaseService,
    required this.notificationService,
    required this.mentorRepository,
    required this.sessionRepository,
    required this.agendaRepository,
    required this.getMentorsUseCase,
    required this.getSessionsUseCase,
    required this.bookMeetingUseCase,
    required this.saveAgendaUseCase,
    required this.roleController,
    required this.authController,
    required this.onboardingController,
    required this.profileController,
    required this.themeController,
    required this.homeController,
    required this.mentorsController,
    required this.sessionsController,
    required this.bookingController,
    required this.agendaController,
  });

  factory AppDependencies.create({
    AppConfig? config,
    LoggerService? logger,
    StorageService? storage,
    FirebaseService? firebaseService,
    NotificationService? notificationService,
    MentorLocalDataSource? mentorDataSource,
    SessionLocalDataSource? sessionDataSource,
    AgendaLocalDataSource? agendaDataSource,
    UserRole initialRole = UserRole.user,
    bool initialOnboardingCompleted = false,
    bool useFirestore = false,
  }) {
    final resolvedConfig = config ?? AppConfig.development();
    final resolvedLogger =
        logger ?? AppLogger(enabled: resolvedConfig.enableLogging);
    final resolvedStorage = storage ?? SharedPreferencesStorageService();
    final resolvedFirebase =
        firebaseService ?? FirebaseService(logger: resolvedLogger);
    final resolvedNotifications = notificationService ??
        (kIsWeb
            ? const NoOpNotificationService()
            : LocalNotificationService(logger: resolvedLogger));

    final MentorRepository mentorRepository = useFirestore
        ? MentorFirestoreRepository(
            firestoreService: resolvedFirebase.firestore,
          )
        : MentorRepositoryImpl(
            localDataSource:
                mentorDataSource ?? const InMemoryMentorLocalDataSource(),
            logger: resolvedLogger,
          );

    final SessionRepository sessionRepository = useFirestore
        ? SessionFirestoreRepository(
            firestoreService: resolvedFirebase.firestore,
          )
        : SessionRepositoryImpl(
            localDataSource:
                sessionDataSource ?? const InMemorySessionLocalDataSource(),
            logger: resolvedLogger,
          );

    final AgendaRepository agendaRepository = useFirestore
        ? AgendaFirestoreRepository(
            firestoreService: resolvedFirebase.firestore,
          )
        : AgendaRepositoryImpl(
            localDataSource:
                agendaDataSource ?? const InMemoryAgendaLocalDataSource(),
            logger: resolvedLogger,
          );

    final getMentorsUseCase = GetMentorsUseCase(mentorRepository);
    final getSessionsUseCase = GetSessionsUseCase(sessionRepository);
    final bookMeetingUseCase = BookMeetingUseCase(sessionRepository);
    final saveAgendaUseCase = SaveAgendaUseCase(agendaRepository);
    final resolvedRoleController = UserRoleController(
      storage: resolvedStorage,
      initialRole: initialRole,
    );
    final resolvedAuthController = AuthController(
      logger: resolvedLogger,
      firebaseService: resolvedFirebase,
      roleController: resolvedRoleController,
    );

    return AppDependencies(
      config: resolvedConfig,
      logger: resolvedLogger,
      storage: resolvedStorage,
      firebaseService: resolvedFirebase,
      notificationService: resolvedNotifications,
      mentorRepository: mentorRepository,
      sessionRepository: sessionRepository,
      agendaRepository: agendaRepository,
      getMentorsUseCase: getMentorsUseCase,
      getSessionsUseCase: getSessionsUseCase,
      bookMeetingUseCase: bookMeetingUseCase,
      saveAgendaUseCase: saveAgendaUseCase,
      roleController: resolvedRoleController,
      authController: resolvedAuthController,
      onboardingController: OnboardingController(
        storage: resolvedStorage,
        initialCompleted: initialOnboardingCompleted,
      ),
      profileController: ProfileController(
        logger: resolvedLogger,
        firebaseService: resolvedFirebase,
        authController: resolvedAuthController,
      ),
      themeController: ThemeController(storage: resolvedStorage),
      homeController: HomeController(
        getMentorsUseCase: getMentorsUseCase,
        getSessionsUseCase: getSessionsUseCase,
        firebaseService: resolvedFirebase,
        authController: resolvedAuthController,
        logger: resolvedLogger,
      ),
      mentorsController: MentorsController(
        getMentorsUseCase: getMentorsUseCase,
      ),
      sessionsController: SessionsController(
        getSessionsUseCase: getSessionsUseCase,
        sessionRepository: sessionRepository,
        authController: resolvedAuthController,
        roleController: resolvedRoleController,
      ),
      bookingController: BookingController(
        sessionRepository: sessionRepository,
        bookMeetingUseCase: bookMeetingUseCase,
      ),
      agendaController: AgendaController(
        agendaRepository: agendaRepository,
        saveAgendaUseCase: saveAgendaUseCase,
        authController: resolvedAuthController,
        roleController: resolvedRoleController,
      ),
    );
  }

  final AppConfig config;
  final LoggerService logger;
  final StorageService storage;
  final FirebaseService firebaseService;
  final NotificationService notificationService;
  final MentorRepository mentorRepository;
  final SessionRepository sessionRepository;
  final AgendaRepository agendaRepository;
  final GetMentorsUseCase getMentorsUseCase;
  final GetSessionsUseCase getSessionsUseCase;
  final BookMeetingUseCase bookMeetingUseCase;
  final SaveAgendaUseCase saveAgendaUseCase;
  final UserRoleController roleController;
  final AuthController authController;
  final OnboardingController onboardingController;
  final ProfileController profileController;
  final ThemeController themeController;
  final HomeController homeController;
  final MentorsController mentorsController;
  final SessionsController sessionsController;
  final BookingController bookingController;
  final AgendaController agendaController;

  void dispose() {
    roleController.dispose();
    authController.dispose();
    onboardingController.dispose();
    profileController.dispose();
    themeController.dispose();
    homeController.dispose();
    mentorsController.dispose();
    sessionsController.dispose();
    bookingController.dispose();
    agendaController.dispose();
    firebaseService.dispose();
  }
}
