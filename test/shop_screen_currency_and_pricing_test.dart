import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/providers.dart';
import 'package:block_streak/screens/shop_screen.dart';
import 'package:block_streak/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().initialize();
  });

  group('Shop Currency & Conversion Logic', () {
    test('Exchange rate: 1\$ is equal to 10 coins', () {
      expect(kCoinsPerDollar, 10);
      expect(coinsToDollars(10), 1.0);
      expect(coinsToDollars(0), 0.0);
      expect(coinsToDollars(30), 3.0);
      expect(coinsToDollars(45), 4.5);
      expect(coinsToDollars(100), 10.0);
      expect(coinsToDollars(350), 35.0);
    });

    test('formatCoinsToDollars formats currency strings properly', () {
      expect(formatCoinsToDollars(10), '\$1.00');
      expect(formatCoinsToDollars(30), '\$3.00');
      expect(formatCoinsToDollars(40), '\$4.00');
      expect(formatCoinsToDollars(50), '\$5.00');
      expect(formatCoinsToDollars(150), '\$15.00');
      expect(formatCoinsToDollars(350), '\$35.00');
      expect(formatCoinsToDollars(5), '\$0.50');
      expect(formatCoinsToDollars(0), '\$0.00');
    });

    test('formatPriceTag displays both dollars and coins', () {
      expect(formatPriceTag(30), '\$3.00 (30 🪙)');
      expect(formatPriceTag(0), 'Free');
      expect(formatPriceTag(200), '\$20.00 (200 🪙)');
    });
  });

  group('ShopScreen Widget UI & Flow', () {
    testWidgets('Top banner tells user coins equal how many dollars with exchange rate', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await StorageService().savePlayerProfile(PlayerProfile(coins: 120));
      final container = ProviderContainer();
      final notifier = container.read(playerProvider.notifier);
      await notifier.initialized;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ShopScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Check that '120 Coins' and '$12.00' and 'USD' are displayed
      expect(find.text('120 Coins'), findsOneWidget);
      expect(find.text('\$12.00'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      expect(find.text('Exchange Rate: \$1.00 = 10 Coins'), findsOneWidget);
      expect(find.text('Watch Video for Coins (+10-50 🪙)'), findsOneWidget);

      // Verify no layout overflows occurred
      expect(tester.takeException(), isNull);
    });

    testWidgets('Power-up cards show price in dollars and coins in light theme', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await StorageService().savePlayerProfile(PlayerProfile(coins: 100));
      final container = ProviderContainer();
      await container.read(playerProvider.notifier).initialized;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: ThemeData.light(),
            home: const ShopScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hammer costs $3.00 (30 coins)
      expect(find.text('\$3.00'), findsOneWidget);
      expect(find.text('30 🪙'), findsOneWidget);
      // Shuffle costs $4.00 (40 coins)
      expect(find.text('\$4.00'), findsOneWidget);
      expect(find.text('40 🪙'), findsOneWidget);
      // Clear Col & Row cost $5.00 (50 coins)
      expect(find.text('\$5.00'), findsNWidgets(2));
      expect(find.text('50 🪙'), findsNWidgets(2));

      expect(tester.takeException(), isNull);
    });

    testWidgets('Power-up cards show price in dollars and coins in dark theme', (tester) async {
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
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: const ShopScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('\$3.00'), findsOneWidget);
      expect(find.text('30 🪙'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Buying with sufficient coins deducts coins and shows success', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Start with 50 coins ($5.00)
      await StorageService().savePlayerProfile(PlayerProfile(coins: 50));
      final container = ProviderContainer();
      await container.read(playerProvider.notifier).initialized;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ShopScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap buy on Hammer (costs 30 coins / $3.00)
      final buyButtons = find.widgetWithText(ElevatedButton, 'Buy');
      expect(buyButtons, findsWidgets);

      await tester.tap(buyButtons.first);
      await tester.pumpAndSettle();

      // User coins should now be 50 - 30 = 20 coins ($2.00)
      expect(container.read(playerProvider).coins, 20);
      expect(find.textContaining('Hammer purchased for \$3.00 (30 coins)!'), findsOneWidget);
    });

    testWidgets('Attempting to buy without enough coins prompts to watch ad', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // User has only 10 coins ($1.00)
      await StorageService().savePlayerProfile(PlayerProfile(coins: 10));
      final container = ProviderContainer();
      await container.read(playerProvider.notifier).initialized;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ShopScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Hammer costs 30 coins ($3.00)
      final buyButtons = find.widgetWithText(ElevatedButton, 'Buy');
      await tester.tap(buyButtons.first);
      await tester.pumpAndSettle();

      // User coins should NOT be deducted
      expect(container.read(playerProvider).coins, 10);

      // Dialog "Need More Coins?" should appear
      expect(find.text('Need More Coins?'), findsOneWidget);
      expect(find.textContaining('You do not have enough coins to purchase Hammer.'), findsOneWidget);
      expect(find.text('\$3.00 (30 🪙)'), findsOneWidget);
      expect(find.text('\$1.00 (10 🪙)'), findsOneWidget);
      expect(find.text('+20 🪙 (≈ \$2.00)'), findsOneWidget);
      expect(find.text('Watch Video'), findsOneWidget);

      // Tap Cancel to dismiss dialog
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Need More Coins?'), findsNothing);
    });

    testWidgets('Themes tab displays prices in dollars and coins and prompts when unaffordable', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // User has only 20 coins ($2.00), Zen Wood costs 350 coins ($35.00)
      await StorageService().savePlayerProfile(PlayerProfile(coins: 20));
      final container = ProviderContainer();
      await container.read(playerProvider.notifier).initialized;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: ShopScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to Themes tab
      await tester.tap(find.text('Themes'));
      await tester.pumpAndSettle();

      // Check Zen Wood price is visible ($35.00 • 350 🪙)
      expect(find.text('\$35.00'), findsOneWidget);
      expect(find.text('350 🪙'), findsOneWidget);

      // Tap unlock button for Zen Wood
      final unlockBtn = find.text('Unlock (350 🪙)');
      expect(unlockBtn, findsOneWidget);
      await tester.tap(unlockBtn);
      await tester.pumpAndSettle();

      // Insufficient coins dialog should appear
      expect(find.text('Need More Coins?'), findsOneWidget);
      expect(find.textContaining('Zen Wood'), findsWidgets);
      expect(find.text('+330 🪙 (≈ \$33.00)'), findsOneWidget);
    });
  });
}
