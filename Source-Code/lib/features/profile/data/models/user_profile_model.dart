import 'package:mentorio/features/profile/domain/entities/user_profile.dart';

/// Firestore data model for [UserProfile].
///
/// New client registrations always serialize `role: 'user'` and
/// `isAdmin: false` to satisfy `firestore.rules` and prevent privilege
/// escalation from untrusted clients.
class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.name,
    required super.email,
    required super.phone,
    super.role = 'user',
    super.goals = const <String>[],
    super.createdAt,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    final rawGoals = json['goals'] as List<dynamic>? ?? <dynamic>[];
    final rawCreatedAt = json['createdAt'];
    DateTime? parsedCreatedAt;
    if (rawCreatedAt is String) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt);
    }

    return UserProfileModel(
      id: (json['id'] ?? json['uid'] ?? '') as String,
      name: (json['displayName'] ?? json['name'] ?? '') as String,
      email: (json['email'] ?? '') as String,
      phone: (json['phone'] ?? '') as String,
      role: (json['role'] as String?) == 'admin' ? 'admin' : 'user',
      goals: rawGoals.map((item) => item.toString()).toList(),
      createdAt: parsedCreatedAt,
    );
  }

  /// Serializes a new normal-user profile payload for Cloud Firestore.
  Map<String, dynamic> toNewUserFirestoreJson() {
    return <String, dynamic>{
      'uid': id,
      'displayName': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'role': 'user',
      'isAdmin': false,
      'goals': goals,
      'createdAt': (createdAt ?? DateTime.now()).toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uid': id,
      'displayName': name.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'role': role,
      'goals': goals,
      if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
    };
  }
}
