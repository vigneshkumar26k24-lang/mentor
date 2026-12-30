/// Typed route path constants for Normal User and Admin navigation flows.
abstract final class AppRoutes {
  // Normal user routes.
  static const String home = '/';
  static const String mentors = '/mentors';
  static const String sessions = '/sessions';
  static const String profile = '/profile';
  static const String settings = '/settings';

  // Admin portal routes.
  static const String adminDashboard = '/admin';
  static const String adminUsers = '/admin/users';
  static const String adminMentors = '/admin/mentors';
  static const String adminSessions = '/admin/sessions';
  static const String adminSettings = '/admin/settings';

  static bool isAdminRoute(String location) =>
      location == adminDashboard || location.startsWith('$adminDashboard/');
}
