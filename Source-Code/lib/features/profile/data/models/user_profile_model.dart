import 'package:mentorio/features/profile/domain/entities/user_profile.dart';

/// Firestore data model for [UserProfile].
///
/// New client registrations always serialize `role: 'user'` and
/// `isAdmin: false`. Profile updates omit `role` and `isAdmin` entirely so
/// clients cannot escalate privileges while passing `firestore.rules`.
class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.name,
    required super.email,
    required super.phone,
    super.role = 'user',
    super.goals = const <String>[],
    super.photoUrl = '',
    super.bio = '',
    super.location = '',
    super.websiteUrl = '',
    super.careerInterests = const <String>[],
    super.educationDegree = '',
    super.educationInstitution = '',
    super.employmentTitle = '',
    super.employmentCompany = '',
    super.createdAt,
    super.updatedAt,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final rawGoals = json['goals'] as List<dynamic>? ?? <dynamic>[];
    final rawInterests =
        json['careerInterests'] as List<dynamic>? ?? <dynamic>[];

    DateTime? parseDate(dynamic value) {
      if (value is String) {
        return DateTime.tryParse(value);
      }
      return null;
    }

    return UserProfileModel(
      id: (json['id'] ?? json['uid'] ?? '') as String,
      name: (json['displayName'] ?? json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      phone: (json['phone'] ?? '') as String,
      role: (json['role'] as String?) == 'admin' ? 'admin' : 'user',
      photoUrl: (json['photoUrl'] ?? '') as String,
      bio: (json['bio'] ?? '') as String,
      location: (json['location'] ?? '') as String,
      websiteUrl: (json['websiteUrl'] ?? '') as String,
      goals: rawGoals.map((item) => item.toString()).toList(),
      careerInterests: rawInterests.map((item) => item.toString()).toList(),
      educationDegree: (json['educationDegree'] ?? '') as String,
      educationInstitution: (json['educationInstitution'] ?? '') as String,
      employmentTitle: (json['employmentTitle'] ?? '') as String,
      employmentCompany: (json['employmentCompany'] ?? '') as String,
      createdAt: parseDate(json['createdAt']),
      updatedAt: parseDate(json['updatedAt']),
    );
  }

  UserProfileModel copyWith({
    String? id,
    String? name,
    String? role,
    String? email,
    String? phone,
    String? photoUrl,
    String? bio,
    String? location,
    String? websiteUrl,
    List<String>? goals,
    List<String>? careerInterests,
    String? educationDegree,
    String? educationInstitution,
    String? employmentTitle,
    String? employmentCompany,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      role: role ?? this.role,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      bio: bio ?? this.bio,
      location: location ?? this.location,
      websiteUrl: websiteUrl ?? this.websiteUrl,
      goals: goals ?? this.goals,
      careerInterests: careerInterests ?? this.careerInterests,
      educationDegree: educationDegree ?? this.educationDegree,
      educationInstitution: educationInstitution ?? this.educationInstitution,
      employmentTitle: employmentTitle ?? this.employmentTitle,
      employmentCompany: employmentCompany ?? this.employmentCompany,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Serializes a new normal-user profile payload for Cloud Firestore.
  Map<String, dynamic> toNewUserFirestoreJson() {
    final nowIso = (createdAt ?? DateTime.now()).toUtc().toIso8601String();
    return <String, dynamic>{
      'uid': id,
      'displayName': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'photoUrl': photoUrl.trim(),
      'bio': bio.trim(),
      'location': location.trim(),
      'websiteUrl': websiteUrl.trim(),
      'role': 'user',
      'isAdmin': false,
      'goals': goals,
      'careerInterests': careerInterests,
      'educationDegree': educationDegree.trim(),
      'educationInstitution': educationInstitution.trim(),
      'employmentTitle': employmentTitle.trim(),
      'employmentCompany': employmentCompany.trim(),
      'createdAt': nowIso,
      'updatedAt': nowIso,
    };
  }

  /// Serializes editable fields for Cloud Firestore updates.
  ///
  /// Intentionally excludes `role`, `isAdmin`, `uid`, and `createdAt` to
  /// respect least-privilege `firestore.rules`.
  Map<String, dynamic> toUpdateFirestoreJson() {
    return <String, dynamic>{
      'displayName': name.trim(),
      'phone': phone.trim(),
      'photoUrl': photoUrl.trim(),
      'bio': bio.trim(),
      'location': location.trim(),
      'websiteUrl': websiteUrl.trim(),
      'goals': goals,
      'careerInterests': careerInterests,
      'educationDegree': educationDegree.trim(),
      'educationInstitution': educationInstitution.trim(),
      'employmentTitle': employmentTitle.trim(),
      'employmentCompany': employmentCompany.trim(),
      'updatedAt': DateTime.now().toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uid': id,
      'displayName': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'photoUrl': photoUrl.trim(),
      'bio': bio.trim(),
      'location': location.trim(),
      'websiteUrl': websiteUrl.trim(),
      'role': role,
      'goals': goals,
      'careerInterests': careerInterests,
      'educationDegree': educationDegree.trim(),
      'educationInstitution': educationInstitution.trim(),
      'employmentTitle': employmentTitle.trim(),
      'employmentCompany': employmentCompany.trim(),
      if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toUtc().toIso8601String(),
    };
  }
}
