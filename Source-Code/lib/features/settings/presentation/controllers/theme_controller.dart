import 'package:flutter/material.dart';
import 'package:mentorio/core/config/app_constants.dart';
import 'package:mentorio/core/services/storage_service.dart';

/// Accessible text size presets selectable by users (especially seniors).
enum AppTextScale {
  standard(1.0, 'Standard'),
  large(1.15, 'Large'),
  extraLarge(1.3, 'Extra Large');

  const AppTextScale(this.factor, this.label);

  final double factor;
  final String label;
}

/// Persists and exposes the active [ThemeMode] and [AppTextScale].
class ThemeController extends ChangeNotifier {
  ThemeController({required StorageService storage}) : _storage = storage;

  final StorageService _storage;
  ThemeMode _themeMode = ThemeMode.system;
  AppTextScale _textScale = AppTextScale.standard;

  ThemeMode get themeMode => _themeMode;
  AppTextScale get textScale => _textScale;

  Future<void> loadThemeMode() async {
    final storedTheme = await _storage.readString(AppConstants.themeModeKey);
    _themeMode = switch (storedTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final storedScale = await _storage.readString(AppConstants.textScaleKey);
    _textScale = switch (storedScale) {
      'large' => AppTextScale.large,
      'extraLarge' => AppTextScale.extraLarge,
      _ => AppTextScale.standard,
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

  Future<void> setTextScale(AppTextScale scale) async {
    if (_textScale == scale) {
      return;
    }
    _textScale = scale;
    await _storage.writeString(AppConstants.textScaleKey, scale.name);
    notifyListeners();
  }
}
