import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';

void main() {
  group('ThemeController', () {
    test('defaults to system and persists updated mode', () async {
      final storage = InMemoryStorageService();
      final controller = ThemeController(storage: storage);

      expect(controller.themeMode, ThemeMode.system);

      await controller.setThemeMode(ThemeMode.dark);
      expect(controller.themeMode, ThemeMode.dark);

      final reloaded = ThemeController(storage: storage);
      await reloaded.loadThemeMode();
      expect(reloaded.themeMode, ThemeMode.dark);

      controller.dispose();
      reloaded.dispose();
    });
  });
}
