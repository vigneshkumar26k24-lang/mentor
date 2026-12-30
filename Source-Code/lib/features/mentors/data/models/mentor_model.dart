import 'package:mentorio/features/mentors/domain/entities/mentor.dart';

/// Data transfer model with JSON mapping for [Mentor].
class MentorModel extends Mentor {
  const MentorModel({
    required super.id,
    required super.name,
    required super.role,
    required super.company,
    required super.skills,
    required super.rating,
    required super.sessionsCompleted,
    required super.isAvailable,
    super.bio = '',
    super.experienceYears = 0,
    super.photoUrl = '',
    super.availabilitySlots = const <String>[],
    super.email = '',
    super.phone = '',
    super.linkedinUrl = '',
    super.location = '',
    super.languages = const <String>['English'],
  });

  factory MentorModel.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['skills'] as List<dynamic>? ?? <dynamic>[];
    final rawSlots =
        json['availabilitySlots'] as List<dynamic>? ?? <dynamic>[];
    final rawLanguages = json['languages'] as List<dynamic>? ?? <dynamic>[];

    return MentorModel(
      id: json['id'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      company: json['company'] as String,
      skills: rawSkills.map((item) => item.toString()).toList(),
      rating: (json['rating'] as num).toDouble(),
      sessionsCompleted: json['sessionsCompleted'] as int,
      isAvailable: json['isAvailable'] as bool? ?? false,
      bio: (json['bio'] ?? '') as String,
      experienceYears: (json['experienceYears'] as num?)?.toInt() ?? 0,
      photoUrl: (json['photoUrl'] ?? '') as String,
      availabilitySlots: rawSlots.map((item) => item.toString()).toList(),
      email: (json['email'] ?? '') as String,
      phone: (json['phone'] ?? '') as String,
      linkedinUrl: (json['linkedinUrl'] ?? '') as String,
      location: (json['location'] ?? '') as String,
      languages: rawLanguages.isEmpty
          ? const <String>['English']
          : rawLanguages.map((item) => item.toString()).toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'role': role,
      'company': company,
      'skills': skills,
      'rating': rating,
      'sessionsCompleted': sessionsCompleted,
      'isAvailable': isAvailable,
      'bio': bio,
      'experienceYears': experienceYears,
      'photoUrl': photoUrl,
      'availabilitySlots': availabilitySlots,
      'email': email,
      'phone': phone,
      'linkedinUrl': linkedinUrl,
      'location': location,
      'languages': languages,
    };
  }
}
