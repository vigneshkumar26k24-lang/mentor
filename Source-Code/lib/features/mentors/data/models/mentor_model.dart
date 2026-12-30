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
  });

  factory MentorModel.fromJson(Map<String, dynamic> json) {
    final rawSkills = json['skills'] as List<dynamic>? ?? <dynamic>[];
    return MentorModel(
      id: json['id'] as String,
      name: json['name'] as String,
      role: json['role'] as String,
      company: json['company'] as String,
      skills: rawSkills.map((item) => item.toString()).toList(),
      rating: (json['rating'] as num).toDouble(),
      sessionsCompleted: json['sessionsCompleted'] as int,
      isAvailable: json['isAvailable'] as bool? ?? false,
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
    };
  }
}
