import 'package:flutter_test/flutter_test.dart';
import 'package:mentorio/core/services/storage_service.dart';
import 'package:mentorio/features/onboarding/presentation/controllers/onboarding_controller.dart';

void main() {
  group('OnboardingController', () {
    test('defaults to incomplete and persists completion status', () async {
      final storage = InMemoryStorageService();
      final controller = OnboardingController(storage: storage);

      expect(controller.isCompleted, isFalse);

      await controller.completeOnboarding();
      expect(controller.isCompleted, isTrue);

      final reloaded = OnboardingController(storage: storage);
      await reloaded.loadStatus();
      expect(reloaded.isCompleted, isTrue);

      await reloaded.resetOnboarding();
      expect(reloaded.isCompleted, isFalse);

      controller.dispose();
      reloaded.dispose();
    });
  });
}
