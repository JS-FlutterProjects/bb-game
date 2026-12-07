import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/providers.dart';
import 'package:block_streak/screens/game_screen.dart';
import 'package:block_streak/services/services.dart';
import 'package:block_streak/widgets/floating_curiosity_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      StorageKeys.gameplayCoachMarksSeen: [
        'game-classic',
        'game-classic-daily',
        'game-adventure',
        'game-timeAttack',
        'game-blast',
      ],
    });
    final storage = StorageService();
    await storage.initialize();
  });

  group('FloatingCuriosityItem Model & Generator Tests', () {
    test('generateRandom produces all 8 types with diverse seeds', () {
      final generatedTypes = <FloatingCuriosityType>{};

      for (int seed = 0; seed < 8; seed++) {
        final rng = math.Random(seed);
        final item = FloatingCuriosityItem.generateRandom(rng);
        generatedTypes.add(item.type);

        expect(item.id.isNotEmpty, isTrue);
        expect(item.label.isNotEmpty, isTrue);
        expect(item.sublabel.isNotEmpty, isTrue);
        expect(item.accentColor, isNotNull);
        expect(item.gradient.length, 2);
      }

      // Check all 8 types can be generated
      for (int i = 0; i < 8; i++) {
        final deterministicItem = FloatingCuriosityItem.generateRandom(
          _MockRandom(i),
        );
        expect(
          deterministicItem.type,
          FloatingCuriosityType.values[i],
          reason: 'Index $i should generate ${FloatingCuriosityType.values[i]}',
        );
      }
    });

    test('Booster curiosity item supports all 6 in-game boosters', () {
      final validBoosters = {
        'hammer',
        'bomb',
        'lightning',
        'shuffle',
        'clearRow',
        'clearCol',
      };

      for (int seed = 0; seed < 30; seed++) {
        final item = FloatingCuriosityItem.generateRandom(_MockRandom(0, seed));
        expect(item.type, FloatingCuriosityType.booster);
        expect(validBoosters.contains(item.boosterKey), isTrue);
        expect(item.label.startsWith('+1 '), isTrue);
        expect(item.sublabel, 'Booster');
      }
    });

    test('Coins item awards between 1 and 10 coins', () {
      for (int subSeed = 0; subSeed < 20; subSeed++) {
        final item = FloatingCuriosityItem.generateRandom(_MockRandom(2, subSeed));
        expect(item.type, FloatingCuriosityType.coins);
        expect(item.coinsAmount, inInclusiveRange(1, 10));
        expect(item.label, '+${item.coinsAmount} Coins!');
      }
    });

    test('Dollar cash item awards \$1.00 equating to 10 shop coins', () {
      final item = FloatingCuriosityItem.generateRandom(_MockRandom(3));
      expect(item.type, FloatingCuriosityType.dollarCash);
      expect(item.dollarAmount, 1.0);
      expect(item.coinsAmount, 10);
      expect(item.label, '+\$1.00 Shop \$!');
      expect(item.sublabel, '10 Coins');
    });

    test('Points item awards 25, 50, 75, or 100 points for level progress', () {
      final validPoints = {25, 50, 75, 100};
      for (int subSeed = 0; subSeed < 10; subSeed++) {
        final item = FloatingCuriosityItem.generateRandom(_MockRandom(1, subSeed));
        expect(item.type, FloatingCuriosityType.points);
        expect(validPoints.contains(item.pointsAmount), isTrue);
        expect(item.sublabel, 'Level Boost');
      }
    });

    test('Bomb hazard item warns of reset and fresh board', () {
      final item = FloatingCuriosityItem.generateRandom(_MockRandom(4));
      expect(item.type, FloatingCuriosityType.bombHazard);
      expect(item.label, 'BOOM! Reset');
      expect(item.sublabel, 'Fresh Board');
    });

    test('Interstitial ad item has video cue and 10 coin reward', () {
      final item = FloatingCuriosityItem.generateRandom(_MockRandom(5));
      expect(item.type, FloatingCuriosityType.interstitialAd);
      expect(item.coinsAmount, 10);
      expect(item.label, 'Ad: +10 🪙');
      expect(item.sublabel, 'Watch Video');
    });

    test('Mystery Gift item bundles coins, points and surprise', () {
      final item = FloatingCuriosityItem.generateRandom(_MockRandom(6));
      expect(item.type, FloatingCuriosityType.mysteryGift);
      expect(item.coinsAmount, 10);
      expect(item.pointsAmount, 50);
      expect(item.sublabel, 'Surprise Box');
    });

    test('Fever Multiplier item gives 2x surge and 50 points', () {
      final item = FloatingCuriosityItem.generateRandom(_MockRandom(7));
      expect(item.type, FloatingCuriosityType.feverMultiplier);
      expect(item.pointsAmount, 50);
      expect(item.label, 'Combo Surge! 🔥');
      expect(item.sublabel, '+2x Multiplier');
    });
  });

  group('FloatingCuriosityWidget Visual & Tap Tests', () {
    testWidgets('Renders in Dark Mode with glowing neon styling and responds to tap', (
      tester,
    ) async {
      FloatingCuriosityItem? tappedItem;
      bool dismissed = false;

      final testItem = FloatingCuriosityItem(
        id: 'test_coins_1',
        type: FloatingCuriosityType.coins,
        coinsAmount: 7,
        label: '+7 Coins!',
        sublabel: 'Currency',
        iconData: Icons.monetization_on_rounded,
        iconEmoji: '🪙',
        accentColor: const Color(0xFFFFB300),
        gradient: const [Color(0xFFFFCA28), Color(0xFFFF8F00)],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: Stack(
              children: [
                FloatingCuriosityWidget(
                  item: testItem,
                  isDark: true,
                  duration: const Duration(milliseconds: 3000),
                  onTapped: (item) => tappedItem = item,
                  onDismissed: () => dismissed = true,
                ),
              ],
            ),
          ),
        ),
      );

      // Advance time so the item floats into the viewport center
      await tester.pump(const Duration(milliseconds: 1500));

      // Verify item contents rendered
      expect(find.text('+7 Coins!'), findsOneWidget);
      expect(find.text('Currency'), findsOneWidget);
      expect(find.byIcon(Icons.monetization_on_rounded), findsOneWidget);

      // Tap on the curiosity item
      await tester.tap(find.text('+7 Coins!'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(tappedItem, isNotNull);
      expect(tappedItem!.coinsAmount, 7);
      expect(dismissed, isTrue);
    });

    testWidgets('Renders in Light Mode and dismisses after completion', (
      tester,
    ) async {
      bool dismissed = false;

      final testItem = FloatingCuriosityItem(
        id: 'test_dollar_1',
        type: FloatingCuriosityType.dollarCash,
        dollarAmount: 1.0,
        coinsAmount: 10,
        label: '+\$1.00 Shop \$!',
        sublabel: '10 Coins',
        iconData: Icons.attach_money_rounded,
        iconEmoji: '💵',
        accentColor: const Color(0xFF10B981),
        gradient: const [Color(0xFF34D399), Color(0xFF059669)],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: Scaffold(
            body: Stack(
              children: [
                FloatingCuriosityWidget(
                  item: testItem,
                  isDark: false,
                  duration: const Duration(milliseconds: 2000),
                  onTapped: (_) {},
                  onDismissed: () => dismissed = true,
                ),
              ],
            ),
          ),
        ),
      );

      // Advance into view
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.text('+\$1.00 Shop \$!'), findsOneWidget);
      expect(find.text('10 Coins'), findsOneWidget);

      // Advance time beyond widget duration to verify auto-dismiss
      await tester.pump(const Duration(milliseconds: 1100));
      expect(dismissed, isTrue);
    });
  });

  group('GameScreen Real-Time Curiosity Integration Tests', () {
    testWidgets('Collecting Booster curiosity item updates inventory in real time', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: GameScreen(
              mode: GameModes.classic,
              isResumed: true,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final state = tester.state<GameScreenState>(find.byType(GameScreen));

      // Initial hammer inventory
      final initialHammerCount = StorageService().getPowerUpInventory()['hammer'] ?? 0;

      // Spawn a hammer booster curiosity item
      final hammerItem = FloatingCuriosityItem(
        id: 'curiosity_hammer',
        type: FloatingCuriosityType.booster,
        boosterKey: 'hammer',
        label: '+1 Hammer!',
        sublabel: 'Booster',
        iconData: Icons.build_rounded,
        iconEmoji: '⚡',
        accentColor: const Color(0xFF00E5FF),
        gradient: const [Color(0xFF00E5FF), Color(0xFF0077FE)],
      );

      state.triggerCuriosityForTesting(hammerItem, const Duration(seconds: 10), true, 0.45);
      await tester.pump();
      // Advance to center of screen (at 5s out of 10s duration, item is at x=326px)
      await tester.pump(const Duration(seconds: 5));

      expect(find.text('+1 Hammer!'), findsOneWidget);

      // Tap the floating booster
      await tester.tap(find.text('+1 Hammer!'));
      await tester.pump(const Duration(milliseconds: 300));

      // Verify power-up inventory incremented in real time
      final afterHammerCount = StorageService().getPowerUpInventory()['hammer'] ?? 0;
      expect(afterHammerCount, initialHammerCount + 1);

      // Verify celebratory SnackBar banner
      expect(find.text('BOOSTER UNLOCKED!'), findsOneWidget);
    });

    testWidgets('Collecting Coins curiosity item updates profile coins in real time', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return const GameScreen(
                  mode: GameModes.classic,
                  isResumed: true,
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final initialCoins = capturedRef.read(playerProvider).coins;

      final state = tester.state<GameScreenState>(find.byType(GameScreen));

      final coinsItem = FloatingCuriosityItem(
        id: 'curiosity_coins_8',
        type: FloatingCuriosityType.coins,
        coinsAmount: 8,
        label: '+8 Coins!',
        sublabel: 'Currency',
        iconData: Icons.monetization_on_rounded,
        iconEmoji: '🪙',
        accentColor: const Color(0xFFFFB300),
        gradient: const [Color(0xFFFFCA28), Color(0xFFFF8F00)],
      );

      state.triggerCuriosityForTesting(coinsItem, const Duration(seconds: 10), true, 0.45);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.text('+8 Coins!'));
      await tester.pump(const Duration(milliseconds: 300));

      // Player profile coins updated in real time
      final updatedCoins = capturedRef.read(playerProvider).coins;
      expect(updatedCoins, initialCoins + 8);
      expect(find.text('COINS COLLECTED!'), findsOneWidget);
    });

    testWidgets('Collecting Dollar cash curiosity item grants \$1.00 (10 Coins) for shop in real time', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return const GameScreen(
                  mode: GameModes.classic,
                  isResumed: true,
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final initialCoins = capturedRef.read(playerProvider).coins;

      final state = tester.state<GameScreenState>(find.byType(GameScreen));

      final dollarItem = FloatingCuriosityItem(
        id: 'curiosity_dollar',
        type: FloatingCuriosityType.dollarCash,
        dollarAmount: 1.0,
        coinsAmount: 10,
        label: '+\$1.00 Shop \$!',
        sublabel: '10 Coins',
        iconData: Icons.attach_money_rounded,
        iconEmoji: '💵',
        accentColor: const Color(0xFF10B981),
        gradient: const [Color(0xFF34D399), Color(0xFF059669)],
      );

      state.triggerCuriosityForTesting(dollarItem, const Duration(seconds: 10), true, 0.45);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.text('+\$1.00 Shop \$!'));
      await tester.pump(const Duration(milliseconds: 300));

      final updatedCoins = capturedRef.read(playerProvider).coins;
      expect(updatedCoins, initialCoins + 10);
      expect(find.text('\$ CASH REWARD!'), findsOneWidget);
    });

    testWidgets('Collecting Points curiosity item boosts score and level progress in real time', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return const GameScreen(
                  mode: GameModes.classic,
                  isResumed: true,
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final initialScore = capturedRef.read(gameProvider)?.score ?? 0;

      final state = tester.state<GameScreenState>(find.byType(GameScreen));

      final pointsItem = FloatingCuriosityItem(
        id: 'curiosity_pts',
        type: FloatingCuriosityType.points,
        pointsAmount: 75,
        label: '+75 PTS!',
        sublabel: 'Level Boost',
        iconData: Icons.star_rounded,
        iconEmoji: '⭐',
        accentColor: const Color(0xFFFFD700),
        gradient: const [Color(0xFFFFE066), Color(0xFFFFA500)],
      );

      state.triggerCuriosityForTesting(pointsItem, const Duration(seconds: 10), true, 0.45);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.text('+75 PTS!'));
      await tester.pump(const Duration(milliseconds: 300));

      final updatedScore = capturedRef.read(gameProvider)?.score ?? 0;
      expect(updatedScore, initialScore + 75);
      expect(find.text('LEVEL PROGRESS BOOST!'), findsOneWidget);
    });

    testWidgets('Collecting Combo Surge boosts combo multiplier in real time', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return const GameScreen(
                  mode: GameModes.classic,
                  isResumed: true,
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final initialCombo = capturedRef.read(gameProvider)?.combo ?? 0;

      final state = tester.state<GameScreenState>(find.byType(GameScreen));

      final surgeItem = FloatingCuriosityItem(
        id: 'curiosity_surge',
        type: FloatingCuriosityType.feverMultiplier,
        pointsAmount: 50,
        label: 'Combo Surge! 🔥',
        sublabel: '+2x Multiplier',
        iconData: Icons.local_fire_department_rounded,
        iconEmoji: '🔥',
        accentColor: const Color(0xFFFF5722),
        gradient: const [Color(0xFFFF7043), Color(0xFFD84315)],
      );

      state.triggerCuriosityForTesting(surgeItem, const Duration(seconds: 10), true, 0.45);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.text('Combo Surge! 🔥'));
      await tester.pump(const Duration(milliseconds: 300));

      final updatedCombo = capturedRef.read(gameProvider)?.combo ?? 0;
      expect(updatedCombo, initialCombo + 2);
      expect(find.text('🔥 COMBO SURGE ACTIVE!'), findsOneWidget);
    });

    testWidgets('Collecting Interstitial Ad grants 10 coins in real time with feedback', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return const GameScreen(
                  mode: GameModes.classic,
                  isResumed: true,
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final initialCoins = capturedRef.read(playerProvider).coins;

      final state = tester.state<GameScreenState>(find.byType(GameScreen));

      final adItem = FloatingCuriosityItem(
        id: 'curiosity_ad',
        type: FloatingCuriosityType.interstitialAd,
        coinsAmount: 10,
        label: 'Ad: +10 🪙',
        sublabel: 'Watch Video',
        iconData: Icons.play_circle_fill_rounded,
        iconEmoji: '🎬',
        accentColor: const Color(0xFF8B5CF6),
        gradient: const [Color(0xFFA78BFA), Color(0xFF6D28D9)],
      );

      state.triggerCuriosityForTesting(adItem, const Duration(seconds: 10), true, 0.45);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.text('Ad: +10 🪙'));
      await tester.pump(const Duration(milliseconds: 300));

      // 10 coins awarded in real time
      final updatedCoins = capturedRef.read(playerProvider).coins;
      expect(updatedCoins, initialCoins + 10);
      expect(find.text('AD REWARD CLAIMED!'), findsOneWidget);
    });

    testWidgets('Bomb hazard triggers reset with fresh board & motivational welcome', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Consumer(
              builder: (context, ref, child) {
                capturedRef = ref;
                return const GameScreen(
                  mode: GameModes.classic,
                  isResumed: true,
                );
              },
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Fill a grid cell to verify reset
      final gameNotifier = capturedRef.read(gameProvider.notifier);
      final testGrid = List.generate(
        10,
        (r) => List<int?>.generate(10, (c) => (r == 0 && c == 0) ? 1 : null),
      );
      gameNotifier.state = gameNotifier.state!.copyWith(grid: testGrid);
      expect(gameNotifier.state!.grid[0][0], 1);

      final state = tester.state<GameScreenState>(find.byType(GameScreen));

      final bombItem = FloatingCuriosityItem(
        id: 'curiosity_bomb',
        type: FloatingCuriosityType.bombHazard,
        label: 'BOOM! Reset',
        sublabel: 'Fresh Board',
        iconData: Icons.crisis_alert_rounded,
        iconEmoji: '💣',
        accentColor: const Color(0xFFEF4444),
        gradient: const [Color(0xFFFF5252), Color(0xFFB71C1C)],
      );

      state.triggerCuriosityForTesting(bombItem, const Duration(seconds: 10), true, 0.45);
      await tester.pump();
      await tester.pump(const Duration(seconds: 5));

      await tester.tap(find.text('BOOM! Reset'));
      // Wait for explosion shake delay (450ms) + restart
      await tester.pump(const Duration(milliseconds: 600));

      // Grid is reset to clear
      final allClear = capturedRef.read(gameProvider)!.grid.every(
        (row) => row.every((c) => c == null),
      );
      expect(allClear, isTrue);

      // Level welcome overlay is shown to motivate the player
      expect(find.text('TAP TO START'), findsOneWidget);
      await tester.tap(find.text('TAP TO START'));
      await tester.pump(const Duration(milliseconds: 500));
    });
  });
}

/// Helper deterministic pseudo-random generator
class _MockRandom implements math.Random {
  final int firstRoll;
  final int subRoll;
  bool _firstCalled = false;

  _MockRandom(this.firstRoll, [this.subRoll = 0]);

  @override
  int nextInt(int max) {
    if (!_firstCalled) {
      _firstCalled = true;
      return firstRoll % max;
    }
    return subRoll % max;
  }

  @override
  bool nextBool() => true;

  @override
  double nextDouble() => 0.5;
}
