import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/providers.dart';
import 'package:block_streak/services/services.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().initialize();
  });

  group('Real-time XP and Level Progress', () {
    test('Default player profile starts at Level 0 with 0% progress', () {
      final player = PlayerProfile();
      expect(player.level, 0);
      expect(player.xp, 0);
      expect(player.totalXp, 0);
      expect(player.levelProgress, 0.0);
      expect(player.xpForNextLevel, 100);

      // Gain 50 XP
      player.addXp(50);
      expect(player.level, 0);
      expect(player.xp, 50);
      expect(player.levelProgress, 0.5);

      // Gain another 50 XP to reach Level 1
      final res = player.addXp(50);
      expect(res.didLevelUp, isTrue);
      expect(player.level, 1);
      expect(player.xp, 0);
      expect(player.levelProgress, 0.0);
    });

    test('PlayerNotifier addXp updates state reactively from level 0', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(playerProvider.notifier);
      await notifier.initialized;
      // Initial state must be level 0 and 0% progress
      final initialLevel = container.read(playerLevelProvider);
      expect(initialLevel, 0);

      final (initXp, initReq, initPercent) = container.read(playerXpProvider);
      expect(initXp, 0);
      expect(initReq, 100);
      expect(initPercent, 0.0);

      // Add XP in real-time
      await notifier.addXp(50);
      final (xp, req, percent) = container.read(playerXpProvider);
      expect(xp, 50);
      expect(req, 100);
      expect(percent, 0.5);
    });
  });

  group('Reactive AdEconomy Provider', () {
    test('StorageService stream broadcasts updates to AdEconomyNotifier', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // Read initial economy
      final economy = container.read(adEconomyProvider);
      expect(economy.gamesCompletedToday, 0);

      // Save an update via StorageService
      final storage = StorageService();
      await storage.initialize();
      final updated = economy.copyWith(
        gamesCompletedToday: 3,
        progressTowardAdFreeDay: 2,
      );
      await storage.saveAdEconomy(updated);

      // Wait a microtask for stream event delivery
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final current = container.read(adEconomyProvider);
      expect(current.gamesCompletedToday, 3);
      expect(current.progressTowardAdFreeDay, 2);
      expect(container.read(adFreeProgressProvider), 2);
    });
  });
}
