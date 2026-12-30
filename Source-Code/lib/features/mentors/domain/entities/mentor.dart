/// Domain entity representing a mentor in the Mentorio directory.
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
    this.bio = '',
    this.experienceYears = 0,
    this.photoUrl = '',
    this.availabilitySlots = const <String>[],
    this.email = '',
    this.phone = '',
    this.linkedinUrl = '',
    this.location = '',
    this.languages = const <String>['English'],
  });

  final String id;
  final String name;
  final String role;
  final String company;
  final List<String> skills;
  final double rating;
  final int sessionsCompleted;
  final bool isAvailable;
  final String bio;
  final int experienceYears;
  final String photoUrl;
  final List<String> availabilitySlots;
  final String email;
  final String phone;
  final String linkedinUrl;
  final String location;
  final List<String> languages;
}
