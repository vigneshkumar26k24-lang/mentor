/// Domain entity representing a platform user managed in the Admin Portal.
class AdminUser {
  const AdminUser({
    required this.id,
    required this.displayName,
    required this.email,
    required this.role,
    this.isActive = true,
    this.phone = '',
    this.createdAt,
    this.sessionsCount = 0,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    final rawCreatedAt = json['createdAt'];
    final createdAt =
        rawCreatedAt is String ? DateTime.tryParse(rawCreatedAt) : null;

    return AdminUser(
      id: (json['id'] ?? '') as String,
      displayName:
          (json['displayName'] ?? json['name'] ?? 'Unknown User') as String,
      email: (json['email'] ?? '') as String,
      role: (json['role'] ?? 'user').toString().trim().toLowerCase(),
      isActive: json['isActive'] as bool? ?? true,
      phone: (json['phone'] ?? '') as String,
      createdAt: createdAt,
      sessionsCount: json['sessionsCount'] as int? ?? 0,
    );
  }

  final String id;
  final String displayName;
  final String email;
  final String role;
  final bool isActive;
  final String phone;
  final DateTime? createdAt;
  final int sessionsCount;

  String get roleLabel => switch (role) {
        'admin' => 'Admin',
        'mentor' => 'Mentor',
        _ => 'User',
      };

  AdminUser copyWith({
    String? id,
    String? displayName,
    String? email,
    String? role,
    bool? isActive,
    String? phone,
    DateTime? createdAt,
    int? sessionsCount,
  }) {
    return AdminUser(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      sessionsCount: sessionsCount ?? this.sessionsCount,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'displayName': displayName,
      'email': email,
      'role': role,
      'isActive': isActive,
      if (phone.isNotEmpty) 'phone': phone,
      if (createdAt != null) 'createdAt': createdAt!.toUtc().toIso8601String(),
      'sessionsCount': sessionsCount,
    };
  }
}

/// Snapshot of live or demo platform KPIs displayed on the Admin Dashboard.
class AdminDashboardStats {
  const AdminDashboardStats({
    required this.totalUsers,
    required this.activeUsers,
    required this.totalMentors,
    required this.activeMentors,
    required this.totalMeetings,
    required this.pendingRequests,
    required this.upcomingMeetings,
    required this.completedSessions,
    required this.cancelledSessions,
    this.isLiveFirebase = false,
  });

  final int totalUsers;
  final int activeUsers;
  final int totalMentors;
  final int activeMentors;
  final int totalMeetings;
  final int pendingRequests;
  final int upcomingMeetings;
  final int completedSessions;
  final int cancelledSessions;
  final bool isLiveFirebase;
}
