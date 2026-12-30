import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/settings/presentation/controllers/theme_controller.dart';

void main() {
  group('ThemeController', () {
    test('defaults to system and standard text scale, persists updates',
        () async {
      final storage = InMemoryStorageService();
      final controller = ThemeController(storage: storage);

      expect(controller.themeMode, ThemeMode.system);
      expect(controller.textScale, AppTextScale.standard);

      await controller.setThemeMode(ThemeMode.dark);
      await controller.setTextScale(AppTextScale.extraLarge);
      expect(controller.themeMode, ThemeMode.dark);
      expect(controller.textScale, AppTextScale.extraLarge);

      final reloaded = ThemeController(storage: storage);
      await reloaded.loadThemeMode();
      expect(reloaded.themeMode, ThemeMode.dark);
      expect(reloaded.textScale, AppTextScale.extraLarge);

      controller.dispose();
      reloaded.dispose();
    });
  });
}
