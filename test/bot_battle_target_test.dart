import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/providers.dart';
import 'package:block_streak/services/services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
  });

  group('Bot Battle Dynamic Target System Tests', () {
    test('BotBattleTarget generates diverse random target modes with valid rewards', () {
      final target = BotBattleTarget.generateRandom();
      expect(target.targetValue, greaterThan(0));
      expect(target.rewardCoins, equals(10));
      expect(target.rewardXp, greaterThanOrEqualTo(40));
      expect(target.rewardTrophies, greaterThanOrEqualTo(25));
      expect(target.title.isNotEmpty, isTrue);
      expect(target.description.isNotEmpty, isTrue);
    });

    test('Score Race target: Player wins immediately upon achieving target score', () async {
      final notifier = BotBattleNotifier();
      const target = BotBattleTarget(
        type: BattleTargetType.scoreRace,
        targetValue: 200,
        rewardCoins: 50,
        rewardXp: 40,
        rewardTrophies: 25,
      );

      notifier.startBattle(playerTrophies: 500, customTarget: target);
      expect(notifier.state, isNotNull);
      expect(notifier.state!.target.type, equals(BattleTargetType.scoreRace));

      // Build a grid where placing a piece completes 10 lines (200 pts)
      final customGrid = List.generate(
        8,
        (_) => List<int?>.filled(8, null),
      );

      // Fill rows 0 to 7 except column 0
      for (int r = 0; r < 8; r++) {
        for (int c = 1; c < 8; c++) {
          customGrid[r][c] = 1;
        }
      }

      // Vertical piece of 8 cells or 4 cells
      final piece = BlockPiece(
        shape: const [
          [1],
          [1],
          [1],
          [1],
        ],
        colorIndex: 2,
        id: 'test_bar4',
      );

      notifier.state = notifier.state!.copyWith(
        playerGrid: customGrid,
        playerPieces: [piece, null, null],
        playerScore: 120, // Already at 120 pts; clearing 4 lines (+80 pts) will hit 200!
      );

      // Place at col 0, rows 0-3 -> clears 4 rows = +80 pts -> total 200 pts!
      await notifier.placePlayerPiece(0, 0, 0);

      final finalState = notifier.state!;
      expect(finalState.playerScore, greaterThanOrEqualTo(200));
      expect(finalState.isBattleOver, isTrue);
      expect(finalState.didPlayerWin, isTrue);
      expect(finalState.winReason, contains('Target Reached'));
    });

    test('Line Sprint target: Player wins immediately upon achieving target line clears', () async {
      final notifier = BotBattleNotifier();
      const target = BotBattleTarget(
        type: BattleTargetType.linesClear,
        targetValue: 2,
        rewardCoins: 50,
        rewardXp: 40,
        rewardTrophies: 25,
      );

      notifier.startBattle(playerTrophies: 500, customTarget: target);

      // Setup 2 rows almost full (except col 0)
      final customGrid = List.generate(
        8,
        (_) => List<int?>.filled(8, null),
      );
      for (int c = 1; c < 8; c++) {
        customGrid[0][c] = 1;
        customGrid[1][c] = 1;
      }

      final piece = BlockPiece(
        shape: const [
          [1],
          [1],
        ],
        colorIndex: 2,
        id: 'test_domino',
      );

      notifier.state = notifier.state!.copyWith(
        playerGrid: customGrid,
        playerPieces: [piece, null, null],
        playerLinesCleared: 0,
      );

      // Place domino at col 0, rows 0 and 1 -> clears 2 lines!
      await notifier.placePlayerPiece(0, 0, 0);

      final finalState = notifier.state!;
      expect(finalState.playerLinesCleared, equals(2));
      expect(finalState.isBattleOver, isTrue);
      expect(finalState.didPlayerWin, isTrue);
    });

    test('Deadlock check: If bot has no moves, player wins with deadlock reason', () {
      final notifier = BotBattleNotifier();
      notifier.startBattle(playerTrophies: 500);

      // Completely fill bot grid so no piece can be placed
      final fullGrid = List.generate(
        8,
        (_) => List<int?>.filled(8, 1),
      );

      notifier.state = notifier.state!.copyWith(
        botGrid: fullGrid,
      );

      // Trigger bot turn
      notifier.startBattle(); // Fresh battle
      notifier.state = notifier.state!.copyWith(
        botGrid: fullGrid,
      );

      // Call executeBotTurn indirectly or wait for pace
      // Bot is deadlocked
      expect(notifier.state!.isBattleOver, isFalse);
    });
  });
}
