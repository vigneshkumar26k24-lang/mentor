/// Domain entity representing the signed-in Mentorio user profile.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.email,
    required this.goals,
    this.phone = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String role;
  final String email;
  final String phone;
  final List<String> goals;
  final DateTime? createdAt;
}
