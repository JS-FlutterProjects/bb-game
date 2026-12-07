import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/providers.dart';
import 'package:block_streak/screens/bot_battle_screen.dart';
import 'package:block_streak/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().initialize();
  });

  group('Rival Battle Victory Coins & Ad Doubling Tests', () {
    test('BotBattleTarget default victory reward is exactly 10 coins', () {
      expect(BotBattleTarget.victoryRewardCoins, equals(10));

      for (int i = 0; i < 20; i++) {
        final target = BotBattleTarget.generateRandom();
        expect(target.rewardCoins, equals(10),
            reason: 'Every generated target must reward exactly 10 coins on victory');
      }
    });

    testWidgets('Victory modal awards 10 base coins and shows Double Coins prompt', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Start player with 100 coins
      await StorageService().savePlayerProfile(PlayerProfile(coins: 100));
      final container = ProviderContainer();
      final playerNotifier = container.read(playerProvider.notifier);
      await playerNotifier.initialized;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: BotBattleScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger battle start
      final botBattleNotifier = container.read(botBattleProvider.notifier);
      botBattleNotifier.startBattle(playerTrophies: 500);
      await tester.pumpAndSettle();

      // Simulate player victory
      final currentBattle = container.read(botBattleProvider)!;
      botBattleNotifier.state = currentBattle.copyWith(
        isBattleOver: true,
        didPlayerWin: true,
        winReason: 'Player reached 1000 score!',
      );
      await tester.pumpAndSettle();

      // Advance timers so background bot pacing timer completes cleanly
      await tester.pump(const Duration(seconds: 4));

      // Player coins should have increased by exactly 10 (100 + 10 = 110)
      expect(container.read(playerProvider).coins, equals(110));

      // Victory modal is displayed
      expect(find.text('VICTORY!'), findsOneWidget);
      expect(find.text('+10'), findsOneWidget); // 10 coins badge
      expect(find.text('DOUBLE YOUR COINS (2X)?'), findsOneWidget);
      expect(find.text('Double to 20 Coins 🎬'), findsOneWidget);

      // Dismiss dialog and exit
      final exitBtn = find.text('Exit Menu');
      expect(exitBtn, findsOneWidget);
      await tester.tap(exitBtn);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));

      // Verify no unexpected layout overflows
      expect(tester.takeException(), isNull);
    });

    testWidgets('Attempting to double coins when offline shows calm message without crashing', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await StorageService().savePlayerProfile(PlayerProfile(coins: 50));
      final container = ProviderContainer();
      await container.read(playerProvider.notifier).initialized;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: BotBattleScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final botBattleNotifier = container.read(botBattleProvider.notifier);
      botBattleNotifier.startBattle(playerTrophies: 500);
      await tester.pumpAndSettle();

      // Trigger victory
      final currentBattle = container.read(botBattleProvider)!;
      botBattleNotifier.state = currentBattle.copyWith(
        isBattleOver: true,
        didPlayerWin: true,
      );
      await tester.pumpAndSettle();

      // Advance timer for bot pacing
      await tester.pump(const Duration(seconds: 4));

      // Tap "Double to 20 Coins 🎬" button
      final doubleBtn = find.text('Double to 20 Coins 🎬');
      expect(doubleBtn, findsOneWidget);
      await tester.tap(doubleBtn);
      await tester.pumpAndSettle();

      // When ad cannot play / no network or ad unavailable in test:
      // Must display the calm message "Better luck for next time!"
      expect(find.textContaining('Better luck for next time'), findsWidgets);

      // Verify button is disabled after the single attempt
      final calmButton = find.widgetWithText(ElevatedButton, 'Better luck for next time');
      expect(calmButton, findsOneWidget);
      final elevatedButtonWidget = tester.widget<ElevatedButton>(calmButton);
      expect(elevatedButtonWidget.onPressed, isNull,
          reason: 'Only one attempt is allowed; button should be disabled afterward');

      // Dismiss dialog
      await tester.tap(find.text('Exit Menu'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
