import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/game_provider.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:block_streak/widgets/level_completion_dialog.dart';
import 'package:block_streak/widgets/level_welcome_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
  });

  group('Level Completion & Grid Clear Tests', () {
    test('resetGridForNewLevel clears the entire grid and generates fresh pieces', () {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.classic);

      // Populate grid with blocks to simulate an active game board
      final activeGrid = List.generate(
        10,
        (r) => List<int?>.generate(10, (c) => (r + c) % 4),
      );
      notifier.state = notifier.state!.copyWith(
        grid: activeGrid,
        score: 450,
        linesCleared: 8,
        blocksPlaced: 32,
        combo: 3,
        maxCombo: 4,
      );

      // Verify grid is currently filled with blocks
      final hasBlocksBefore = notifier.state!.grid.any(
        (row) => row.any((cell) => cell != null),
      );
      expect(hasBlocksBefore, isTrue);

      // Execute level reset for new level
      notifier.resetGridForNewLevel(playerLevel: 2);

      // The grid MUST be completely clear on the new level start!
      final allEmptyAfter = notifier.state!.grid.every(
        (row) => row.every((cell) => cell == null),
      );
      expect(allEmptyAfter, isTrue, reason: 'Grid must be completely cleared for new level');

      // Pieces must be refreshed (3 pieces ready to play)
      expect(notifier.state!.availablePieces.length, 3);
      expect(notifier.state!.availablePieces.every((p) => p != null), isTrue);

      // Career stats are preserved
      expect(notifier.state!.score, 450);
      expect(notifier.state!.linesCleared, 8);
      expect(notifier.state!.blocksPlaced, 32);
      expect(notifier.state!.maxCombo, 4);
      expect(notifier.state!.combo, 0); // combo resets
    });

    test('resetGridForNewLevel on Thematic Shape Garden respects unlock matrix', () {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.thematic, playerLevel: 3);

      notifier.resetGridForNewLevel(playerLevel: 3);

      // Verify grid was initialized according to thematic shape (Heart pattern at level 3)
      expect(notifier.state!.grid.length, 8);
      expect(notifier.state!.grid[0].length, 8);
      // Playable cells are empty (null), not filled
      final hasOccupiedBlocks = notifier.state!.grid.any(
        (row) => row.any((cell) => cell != null && cell >= 0),
      );
      expect(hasOccupiedBlocks, isFalse);
    });
  });

  group('Level Welcome Overlay Widget Tests', () {
    testWidgets('showLevelWelcome renders animated level badge, tier title, and dismisses on tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    showLevelWelcome(
                      context: context,
                      level: 5,
                      accentColor: Colors.deepPurple,
                    );
                  },
                  child: const Text('Show Welcome'),
                );
              },
            ),
          ),
        ),
      );

      // Tap button to trigger welcome overlay
      await tester.tap(find.text('Show Welcome'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Level number and Tier title should be visible
      expect(find.text('LEVEL 5'), findsOneWidget);
      expect(find.text('GRINDER'), findsOneWidget);
      expect(find.text('TAP TO START'), findsOneWidget);

      // Tap anywhere to dismiss
      await tester.tap(find.text('TAP TO START'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Overlay is dismissed
      expect(find.text('LEVEL 5'), findsNothing);
    });

    testWidgets('showLevelWelcome adapts tier styling for high levels (PRO, ELITE, LEGEND)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    showLevelWelcome(
                      context: context,
                      level: 15,
                    );
                  },
                  child: const Text('Show Pro Welcome'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Pro Welcome'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('LEVEL 15'), findsOneWidget);
      expect(find.text('PRO'), findsOneWidget);

      // Dismiss overlay
      await tester.tap(find.text('TAP TO START'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    });
  });

  group('Level Completion Dialog Workflow Tests', () {
    testWidgets('LevelCompletionDialog offers Next Level, Comeback to Start, and Claim & Home', (tester) async {
      bool continueTapped = false;
      bool comebackTapped = false;
      bool homeTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LevelCompletionDialog(
              completedLevel: 1,
              newLevel: 2,
              score: 250,
              linesCleared: 5,
              maxCombo: 2,
              onContinue: () => continueTapped = true,
              onRestartBeginning: () => comebackTapped = true,
              onHome: () => homeTapped = true,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify level badges & rewards
      expect(find.text('LEVEL 1 COMPLETED!'), findsOneWidget);
      expect(find.text('+50 Coins'), findsOneWidget);
      expect(find.text('+1 Shuffle Booster'), findsOneWidget);

      // Verify action buttons
      expect(find.text('Continue to Level 2 🚀'), findsOneWidget);
      expect(find.text('Comeback ↺'), findsOneWidget);
      expect(find.text('Claim & Home'), findsOneWidget);

      // Tap Next Level
      await tester.tap(find.text('Continue to Level 2 🚀'));
      expect(continueTapped, isTrue);

      // Tap Comeback
      await tester.tap(find.text('Comeback ↺'));
      expect(comebackTapped, isTrue);

      // Tap Claim & Home
      await tester.tap(find.text('Claim & Home'));
      expect(homeTapped, isTrue);
    });
  });
}
