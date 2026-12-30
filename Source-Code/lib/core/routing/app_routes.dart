/// Typed route path constants for Public, Normal User, and Admin flows.
abstract final class AppRoutes {
  // Public entry routes (splash, onboarding, authentication, recovery).
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String authEntry = '/sign-in';
  static const String login = '/login';
  static const String adminLogin = '/admin-login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String verifyEmail = '/verify-email';

  // Normal user routes.
  static const String home = '/';
  static const String notifications = '/notifications';
  static const String tasks = '/tasks';
  static String tasksForSession(String sessionId) =>
      '$tasks?sessionId=${Uri.encodeQueryComponent(sessionId)}';
  static const String mentors = '/mentors';
  static String mentorDetail(String mentorId) => '$mentors/$mentorId';
  static const String sessions = '/sessions';
  static const String meetingHistory = '/sessions/history';
  static String meetingHistoryWithStatus(String statusName) =>
      '$meetingHistory?status=${Uri.encodeQueryComponent(statusName)}';
  static String meetingDetail(String sessionId) =>
      '$sessions/${Uri.encodeComponent(sessionId)}';
  static const String bookMeeting = '/sessions/book';
  static String bookMeetingFor(String mentorId) =>
      '$bookMeeting?mentorId=${Uri.encodeQueryComponent(mentorId)}';
  static String meetingAgenda(String sessionId) =>
      '$sessions/${Uri.encodeComponent(sessionId)}/agenda';
  static String editMeetingAgenda(String sessionId) =>
      '$sessions/${Uri.encodeComponent(sessionId)}/agenda/edit';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String settings = '/settings';

  // Admin portal routes.
  static const String adminDashboard = '/admin';
  static const String adminUsers = '/admin/users';
  static const String adminMentors = '/admin/mentors';
  static const String adminSessions = '/admin/sessions';
  static const String adminReports = '/admin/reports';
  static const String adminSettings = '/admin/settings';

  static bool isAdminRoute(String location) =>
      location == adminDashboard || location.startsWith('$adminDashboard/');

  static bool isPublicRoute(String location) =>
      location == splash ||
      location == onboarding ||
      location == authEntry ||
      location == login ||
      location == adminLogin ||
      location == register ||
      location == forgotPassword ||
      location == verifyEmail;
}
