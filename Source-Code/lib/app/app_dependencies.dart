import 'package:flutter/foundation.dart';
import 'package:mentorio/core/auth/auth_controller.dart';
import 'package:mentorio/core/auth/user_role_controller.dart';
import 'package:mentorio/core/config/app_config.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/services/notification_service.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/admin/presentation/controllers/admin_controller.dart';
import 'package:mentorio/features/home/presentation/controllers/home_controller.dart';
import 'package:mentorio/features/mentors/data/datasources/mentor_local_datasource.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_firestore_repository.dart';
import 'package:mentorio/features/mentors/data/repositories/mentor_repository_impl.dart';
import 'package:mentorio/features/mentors/domain/repositories/mentor_repository.dart';
import 'package:mentorio/features/mentors/domain/usecases/get_mentors_usecase.dart';
import 'package:mentorio/features/mentors/presentation/controllers/mentors_controller.dart';
import 'package:mentorio/features/notifications/data/datasources/notification_local_datasource.dart';
import 'package:mentorio/features/notifications/data/repositories/notification_firestore_repository.dart';
import 'package:mentorio/features/notifications/data/repositories/notification_repository_impl.dart';
import 'package:mentorio/features/notifications/domain/repositories/notification_repository.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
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
import 'package:mentorio/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:mentorio/features/tasks/data/repositories/task_firestore_repository.dart';
import 'package:mentorio/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:mentorio/features/tasks/domain/repositories/task_repository.dart';
import 'package:mentorio/features/tasks/domain/usecases/save_task_usecase.dart';
import 'package:mentorio/features/tasks/presentation/controllers/tasks_controller.dart';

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
    required this.taskRepository,
    required this.notificationRepository,
    required this.getMentorsUseCase,
    required this.getSessionsUseCase,
    required this.bookMeetingUseCase,
    required this.saveAgendaUseCase,
    required this.saveTaskUseCase,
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
    required this.tasksController,
    required this.notificationsController,
    required this.adminController,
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
    TaskLocalDataSource? taskDataSource,
    NotificationLocalDataSource? notificationDataSource,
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

    final TaskRepository taskRepository = useFirestore
        ? TaskFirestoreRepository(
            firestoreService: resolvedFirebase.firestore,
          )
        : TaskRepositoryImpl(
            localDataSource:
                taskDataSource ?? const InMemoryTaskLocalDataSource(),
            logger: resolvedLogger,
          );

    final NotificationRepository notificationRepository = useFirestore
        ? NotificationFirestoreRepository(
            firestoreService: resolvedFirebase.firestore,
          )
        : NotificationRepositoryImpl(
            localDataSource: notificationDataSource ??
                const InMemoryNotificationLocalDataSource(),
            logger: resolvedLogger,
          );

    final getMentorsUseCase = GetMentorsUseCase(mentorRepository);
    final getSessionsUseCase = GetSessionsUseCase(sessionRepository);
    final bookMeetingUseCase = BookMeetingUseCase(sessionRepository);
    final saveAgendaUseCase = SaveAgendaUseCase(agendaRepository);
    final saveTaskUseCase = SaveTaskUseCase(taskRepository);
    final resolvedRoleController = UserRoleController(
      storage: resolvedStorage,
      initialRole: initialRole,
    );
    final resolvedAuthController = AuthController(
      logger: resolvedLogger,
      firebaseService: resolvedFirebase,
      roleController: resolvedRoleController,
    );

    final notificationsController = NotificationsController(
      notificationRepository: notificationRepository,
      storage: resolvedStorage,
      notificationService: resolvedNotifications,
      authController: resolvedAuthController,
      logger: resolvedLogger,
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
      taskRepository: taskRepository,
      notificationRepository: notificationRepository,
      getMentorsUseCase: getMentorsUseCase,
      getSessionsUseCase: getSessionsUseCase,
      bookMeetingUseCase: bookMeetingUseCase,
      saveAgendaUseCase: saveAgendaUseCase,
      saveTaskUseCase: saveTaskUseCase,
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
        taskRepository: taskRepository,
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
      tasksController: TasksController(
        taskRepository: taskRepository,
        saveTaskUseCase: saveTaskUseCase,
        authController: resolvedAuthController,
      ),
      notificationsController: notificationsController,
      adminController: AdminController(
        firebaseService: resolvedFirebase,
        notificationsController: notificationsController,
        logger: resolvedLogger,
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
  final TaskRepository taskRepository;
  final NotificationRepository notificationRepository;
  final GetMentorsUseCase getMentorsUseCase;
  final GetSessionsUseCase getSessionsUseCase;
  final BookMeetingUseCase bookMeetingUseCase;
  final SaveAgendaUseCase saveAgendaUseCase;
  final SaveTaskUseCase saveTaskUseCase;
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
  final TasksController tasksController;
  final NotificationsController notificationsController;
  final AdminController adminController;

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
    tasksController.dispose();
    notificationsController.dispose();
    adminController.dispose();
    firebaseService.dispose();
  }
}
