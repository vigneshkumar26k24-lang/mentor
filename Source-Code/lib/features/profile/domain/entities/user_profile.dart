/// Domain entity representing the signed-in Mentorio user profile.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.email,
    required this.goals,
    this.phone = '',
    this.photoUrl = '',
    this.bio = '',
    this.location = '',
    this.websiteUrl = '',
    this.careerInterests = const <String>[],
    this.educationDegree = '',
    this.educationInstitution = '',
    this.employmentTitle = '',
    this.employmentCompany = '',
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String name;
  final String role;
  final String email;
  final String phone;
  final String photoUrl;
  final String bio;
  final String location;
  final String websiteUrl;
  final List<String> goals;
  final List<String> careerInterests;
  final String educationDegree;
  final String educationInstitution;
  final String employmentTitle;
  final String employmentCompany;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}
