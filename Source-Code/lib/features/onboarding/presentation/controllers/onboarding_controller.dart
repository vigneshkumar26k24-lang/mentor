import 'package:flutter/foundation.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/services/storage_service.dart';

/// Persists whether the user has completed the Mentorio onboarding flow.
class OnboardingController extends ChangeNotifier {
  OnboardingController({
    required StorageService storage,
    bool initialCompleted = false,
  })  : _storage = storage,
        _isCompleted = initialCompleted;

  final StorageService _storage;
  bool _isCompleted;

  bool get isCompleted => _isCompleted;

  Future<void> loadStatus() async {
    final stored = await _storage.readString(AppConstants.onboardingCompleteKey);
    final completed = stored == 'true';
    if (_isCompleted != completed) {
      _isCompleted = completed;
      notifyListeners();
    }
  }

  Future<void> completeOnboarding() async {
    if (_isCompleted) {
      return;
    }
    _isCompleted = true;
    await _storage.writeString(AppConstants.onboardingCompleteKey, 'true');
    notifyListeners();
  }

  Future<void> resetOnboarding() async {
    _isCompleted = false;
    await _storage.remove(AppConstants.onboardingCompleteKey);
    notifyListeners();
  }
}
