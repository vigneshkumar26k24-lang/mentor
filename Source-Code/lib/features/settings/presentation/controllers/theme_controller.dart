import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/services/storage_service.dart';

/// Persists and exposes the active [ThemeMode] for the application.
class ThemeController extends ChangeNotifier {
  ThemeController({required StorageService storage}) : _storage = storage;

  final StorageService _storage;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  Future<void> loadThemeMode() async {
    final stored = await _storage.readString(AppConstants.themeModeKey);
    _themeMode = switch (stored) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) {
      return;
    }
    _themeMode = mode;
    await _storage.writeString(AppConstants.themeModeKey, mode.name);
    notifyListeners();
  }
}
