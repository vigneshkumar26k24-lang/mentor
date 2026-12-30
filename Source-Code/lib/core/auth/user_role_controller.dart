import 'package:flutter/foundation.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/services/storage_service.dart';

/// Application role controlling which navigation shell and routes are active.
///
/// In production, drive [UserRoleController.setRole] from Firebase Auth custom
/// claims or the signed-in user's Firestore profile document (`users/{uid}`).
enum UserRole {
  user('User Workspace'),
  admin('Admin Portal');

  const UserRole(this.label);

  final String label;

  bool get isAdmin => this == UserRole.admin;
}

/// Persists and exposes the active [UserRole] for role-based navigation.
class UserRoleController extends ChangeNotifier {
  UserRoleController({
    required StorageService storage,
    UserRole initialRole = UserRole.user,
  })  : _storage = storage,
        _role = initialRole;

  final StorageService _storage;
  UserRole _role;

  UserRole get role => _role;
  bool get isAdmin => _role == UserRole.admin;

  Future<void> loadRole() async {
    final stored = await _storage.readString(AppConstants.userRoleKey);
    final nextRole = stored == UserRole.admin.name
        ? UserRole.admin
        : UserRole.user;
    if (_role != nextRole) {
      _role = nextRole;
      notifyListeners();
    }
  }

  Future<void> setRole(UserRole nextRole) async {
    if (_role == nextRole) {
      return;
    }
    _role = nextRole;
    await _storage.writeString(AppConstants.userRoleKey, nextRole.name);
    notifyListeners();
  }

  Future<void> toggleRole() {
    return setRole(isAdmin ? UserRole.user : UserRole.admin);
  }
}
