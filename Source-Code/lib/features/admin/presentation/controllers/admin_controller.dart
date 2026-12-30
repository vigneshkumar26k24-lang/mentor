import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:mentorio/core/services/firebase/firestore_service.dart';
import 'package:mentorio/core/services/firebase_service.dart';
import 'package:mentorio/core/services/logger_service.dart';
import 'package:mentorio/core/utils/date_formatter.dart';
import 'package:mentorio/features/admin/domain/entities/admin_user.dart';
import 'package:mentorio/features/mentors/data/models/mentor_model.dart';
import 'package:mentorio/features/mentors/domain/entities/mentor.dart';
import 'package:mentorio/features/notifications/domain/entities/app_notification.dart';
import 'package:mentorio/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:mentorio/features/sessions/data/models/mentorship_session_model.dart';
import 'package:mentorio/features/sessions/domain/entities/mentorship_session.dart';

/// Unified controller for Phase 4 Admin Portal operations:
/// live dashboard KPIs, user administration, mentor management, meeting
/// approval/reschedule/cancellation with notifications, and analytics/CSV export.
class AdminController extends ChangeNotifier {
  AdminController({
    FirebaseService? firebaseService,
    NotificationsController? notificationsController,
    LoggerService logger = const AppLogger(enabled: false),
    List<AdminUser>? initialUsers,
  })  : _firebaseService = firebaseService,
        _notificationsController = notificationsController,
        _logger = logger,
        _users = List<AdminUser>.from(initialUsers ?? _seedUsers);

  final FirebaseService? _firebaseService;
  final NotificationsController? _notificationsController;
  final LoggerService _logger;

  static final List<AdminUser> _seedUsers = <AdminUser>[
    AdminUser(
      id: 'u-1',
      displayName: 'Alex Morgan',
      email: 'alex.morgan@mentorio.example',
      role: 'user',
      isActive: true,
      phone: '+1 555 010 1001',
      createdAt: DateTime(2026, 10, 12),
      sessionsCount: 5,
    ),
    AdminUser(
      id: 'm-1',
      displayName: 'Priya Nair',
      email: 'priya.nair@mentorio.example',
      role: 'mentor',
      isActive: true,
      phone: '+91 98450 11223',
      createdAt: DateTime(2026, 8, 4),
      sessionsCount: 64,
    ),
    AdminUser(
      id: 'm-2',
      displayName: 'Daniel Brooks',
      email: 'daniel.brooks@mentorio.example',
      role: 'mentor',
      isActive: true,
      phone: '+1 512 555 0148',
      createdAt: DateTime(2026, 9, 18),
      sessionsCount: 42,
    ),
    AdminUser(
      id: 'admin-1',
      displayName: 'Samira Khan',
      email: 'samira.khan@mentorio.example',
      role: 'admin',
      isActive: true,
      phone: '+44 20 7946 0011',
      createdAt: DateTime(2026, 7, 1),
      sessionsCount: 0,
    ),
    AdminUser(
      id: 'u-2',
      displayName: 'Lucas Meyer',
      email: 'lucas.meyer@mentorio.example',
      role: 'user',
      isActive: false,
      phone: '+49 30 555 0188',
      createdAt: DateTime(2026, 11, 20),
      sessionsCount: 1,
    ),
  ];

  List<AdminUser> _users;
  List<Mentor> _liveMentors = const <Mentor>[];
  List<MentorshipSession> _liveSessions = const <MentorshipSession>[];
  bool _isLiveSubscribed = false;
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  StreamSubscription<List<Map<String, dynamic>>>? _usersSub;
  StreamSubscription<List<Map<String, dynamic>>>? _mentorsSub;
  StreamSubscription<List<Map<String, dynamic>>>? _sessionsSub;

  List<AdminUser> get users => List<AdminUser>.unmodifiable(_users);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLiveFirebase => _firebaseService?.isInitialized ?? false;

  /// Subscribes to live Firestore collections when Firebase is initialized.
  Future<void> startLiveSync() async {
    if (!isLiveFirebase || _isLiveSubscribed) {
      return;
    }
    _isLiveSubscribed = true;
    _isLoading = true;
    _notify();

    final firestore = _firebaseService!.firestore;

    void onStreamError(Object error) {
      _logger.error(
        'Admin live stream error: $error',
        tag: 'AdminController',
      );
      _errorMessage = 'Unable to sync live Firestore data.';
      _isLoading = false;
      _notify();
    }

    _usersSub = firestore
        .watchCollection(FirestoreCollections.users)
        .listen(
      (docs) {
        _users = docs.map(AdminUser.fromJson).toList();
        _isLoading = false;
        _notify();
      },
      onError: onStreamError,
    );

    _mentorsSub = firestore
        .watchCollection(FirestoreCollections.mentors)
        .listen(
      (docs) {
        _liveMentors = docs.map(MentorModel.fromJson).toList();
        _notify();
      },
      onError: onStreamError,
    );

    _sessionsSub = firestore
        .watchCollection(FirestoreCollections.sessions)
        .listen(
      (docs) {
        _liveSessions = docs.map(MentorshipSessionModel.fromJson).toList();
        _notify();
      },
      onError: onStreamError,
    );
  }

  /// Computes platform KPIs from live Firestore streams or provided local lists.
  AdminDashboardStats computeStats({
    required List<Mentor> fallbackMentors,
    required List<MentorshipSession> fallbackSessions,
  }) {
    final mentors = isLiveFirebase && _liveMentors.isNotEmpty
        ? _liveMentors
        : fallbackMentors;
    final sessions = isLiveFirebase && _liveSessions.isNotEmpty
        ? _liveSessions
        : fallbackSessions;

    return AdminDashboardStats(
      totalUsers: _users.length,
      activeUsers: _users.where((u) => u.isActive).length,
      totalMentors: mentors.length,
      activeMentors: mentors.where((m) => m.isAvailable).length,
      totalMeetings: sessions.length,
      pendingRequests:
          sessions.where((s) => s.status == SessionStatus.requested).length,
      upcomingMeetings:
          sessions.where((s) => s.status == SessionStatus.upcoming).length,
      completedSessions:
          sessions.where((s) => s.status == SessionStatus.completed).length,
      cancelledSessions:
          sessions.where((s) => s.status == SessionStatus.cancelled).length,
      isLiveFirebase: isLiveFirebase,
    );
  }

  // --- 20. User Administration ---

  Future<void> setUserActive(String userId, bool isActive) async {
    if (isLiveFirebase) {
      await _firebaseService!.firestore.updateDocument(
        collection: FirestoreCollections.users,
        docId: userId,
        data: <String, dynamic>{
          'isActive': isActive,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
      return;
    }
    _users = _users
        .map((u) => u.id == userId ? u.copyWith(isActive: isActive) : u)
        .toList();
    _notify();
  }

  Future<void> setUserRole(String userId, String role) async {
    final normalized = switch (role.trim().toLowerCase()) {
      'admin' => 'admin',
      'mentor' => 'mentor',
      _ => 'user',
    };
    if (isLiveFirebase) {
      await _firebaseService!.firestore.updateDocument(
        collection: FirestoreCollections.users,
        docId: userId,
        data: <String, dynamic>{
          'role': normalized,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
      return;
    }
    _users = _users
        .map((u) => u.id == userId ? u.copyWith(role: normalized) : u)
        .toList();
    _notify();
  }

  // --- 21. Mentor Administration ---

  Future<void> saveMentor(Mentor mentor) async {
    if (isLiveFirebase) {
      final model = MentorModel(
        id: mentor.id,
        name: mentor.name,
        role: mentor.role,
        company: mentor.company,
        skills: mentor.skills,
        rating: mentor.rating,
        sessionsCompleted: mentor.sessionsCompleted,
        isAvailable: mentor.isAvailable,
        bio: mentor.bio,
        experienceYears: mentor.experienceYears,
        photoUrl: mentor.photoUrl,
        availabilitySlots: mentor.availabilitySlots,
        email: mentor.email,
        phone: mentor.phone,
        linkedinUrl: mentor.linkedinUrl,
        location: mentor.location,
        languages: mentor.languages,
      );
      await _firebaseService!.firestore.setDocument(
        collection: FirestoreCollections.mentors,
        docId: mentor.id,
        data: model.toJson(),
      );
    }
    _notify();
  }

  Future<void> setMentorAvailability(String mentorId, bool isAvailable) async {
    if (isLiveFirebase) {
      await _firebaseService!.firestore.updateDocument(
        collection: FirestoreCollections.mentors,
        docId: mentorId,
        data: <String, dynamic>{'isAvailable': isAvailable},
      );
    }
    _notify();
  }

  // --- 22. Meeting Administration (with user notifications) ---

  Future<void> approveMeeting(MentorshipSession session) async {
    if (isLiveFirebase) {
      await _firebaseService!.firestore.updateDocument(
        collection: FirestoreCollections.sessions,
        docId: session.id,
        data: <String, dynamic>{
          'status': SessionStatus.upcoming.name,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
    }
    await _notifyUser(
      targetUserId: session.menteeId,
      title: 'Meeting Approved',
      body:
          'Your meeting "${session.topic}" with ${session.mentorName} on ${DateFormatter.dateAndTime(session.scheduledAt)} has been approved.',
      type: AppNotificationType.meetingApproved,
      sessionId: session.id,
    );
  }

  Future<void> rejectMeeting(
    MentorshipSession session, {
    String reason = '',
  }) async {
    final trimmedReason = reason.trim().isEmpty
        ? 'Booking request was declined by an administrator.'
        : reason.trim();
    if (isLiveFirebase) {
      await _firebaseService!.firestore.updateDocument(
        collection: FirestoreCollections.sessions,
        docId: session.id,
        data: <String, dynamic>{
          'status': SessionStatus.cancelled.name,
          'cancellationReason': trimmedReason,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
    }
    await _notifyUser(
      targetUserId: session.menteeId,
      title: 'Booking Request Declined',
      body: '"${session.topic}" with ${session.mentorName}: $trimmedReason',
      type: AppNotificationType.meetingCancelled,
      sessionId: session.id,
    );
  }

  Future<void> rescheduleMeeting(
    MentorshipSession session, {
    required DateTime newScheduledAt,
  }) async {
    if (isLiveFirebase) {
      await _firebaseService!.firestore.updateDocument(
        collection: FirestoreCollections.sessions,
        docId: session.id,
        data: <String, dynamic>{
          'scheduledAt': newScheduledAt.toUtc().toIso8601String(),
          'status': SessionStatus.upcoming.name,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
    }
    await _notifyUser(
      targetUserId: session.menteeId,
      title: 'Meeting Rescheduled',
      body:
          '"${session.topic}" with ${session.mentorName} was rescheduled to ${DateFormatter.dateAndTime(newScheduledAt)}.',
      type: AppNotificationType.meetingReminder,
      sessionId: session.id,
    );
  }

  Future<void> cancelMeeting(
    MentorshipSession session, {
    String reason = '',
  }) async {
    final trimmedReason = reason.trim().isEmpty
        ? 'Cancelled by an administrator.'
        : reason.trim();
    if (isLiveFirebase) {
      await _firebaseService!.firestore.updateDocument(
        collection: FirestoreCollections.sessions,
        docId: session.id,
        data: <String, dynamic>{
          'status': SessionStatus.cancelled.name,
          'cancellationReason': trimmedReason,
          'updatedAt': DateTime.now().toUtc().toIso8601String(),
        },
      );
    }
    await _notifyUser(
      targetUserId: session.menteeId,
      title: 'Meeting Cancelled',
      body: '"${session.topic}" with ${session.mentorName}: $trimmedReason',
      type: AppNotificationType.meetingCancelled,
      sessionId: session.id,
    );
  }

  Future<void> _notifyUser({
    required String targetUserId,
    required String title,
    required String body,
    required AppNotificationType type,
    required String sessionId,
  }) async {
    await _notificationsController?.emitEventNotification(
      userIdOverride: targetUserId.isNotEmpty ? targetUserId : null,
      title: title,
      body: body,
      type: type,
      relatedSessionId: sessionId,
    );
  }

  // --- 23. Reports & CSV Export ---

  String buildMeetingsCsvReport(List<MentorshipSession> sessions) {
    final buffer = StringBuffer()
      ..writeln('Session ID,Topic,Mentor,Date,Duration (min),Status,Purpose');
    for (final s in sessions) {
      buffer.writeln(
        '${_csv(s.id)},${_csv(s.topic)},${_csv(s.mentorName)},'
        '${_csv(s.scheduledAt.toIso8601String())},${s.durationMinutes},'
        '${_csv(s.status.label)},${_csv(s.purpose)}',
      );
    }
    return buffer.toString();
  }

  String buildMentorsCsvReport(List<Mentor> mentors) {
    final buffer = StringBuffer()
      ..writeln(
        'Mentor ID,Name,Role,Company,Experience (yrs),Rating,Sessions Completed,Status',
      );
    for (final m in mentors) {
      buffer.writeln(
        '${_csv(m.id)},${_csv(m.name)},${_csv(m.role)},${_csv(m.company)},'
        '${m.experienceYears},${m.rating.toStringAsFixed(1)},'
        '${m.sessionsCompleted},${m.isAvailable ? 'Approved' : 'Inactive'}',
      );
    }
    return buffer.toString();
  }

  String _csv(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_usersSub?.cancel());
    unawaited(_mentorsSub?.cancel());
    unawaited(_sessionsSub?.cancel());
    super.dispose();
  }
}
