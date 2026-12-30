/// Domain entity representing a mentor in Mentorio.
class Mentor {
  const Mentor({
    required this.id,
    required this.name,
    required this.role,
    required this.company,
    required this.skills,
    required this.rating,
    required this.sessionsCompleted,
    required this.isAvailable,
  });

  final String id;
  final String name;
  final String role;
  final String company;
  final List<String> skills;
  final double rating;
  final int sessionsCompleted;
  final bool isAvailable;
}
