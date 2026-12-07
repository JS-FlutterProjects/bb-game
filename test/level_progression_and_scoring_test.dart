import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/game_provider.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:block_streak/widgets/score_milestone_banner.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
  });

  group('Small Levels & XP Progression Tests', () {
    test('XP progression formula produces bite-sized, approachable targets', () {
      final profile = PlayerProfile();

      profile.level = 0;
      expect(profile.xpForNextLevel, 100);

      profile.level = 1;
      expect(profile.xpForNextLevel, 150);

      profile.level = 2;
      expect(profile.xpForNextLevel, 220);

      profile.level = 3;
      expect(profile.xpForNextLevel, 300);

      profile.level = 4;
      expect(profile.xpForNextLevel, 400);

      profile.level = 5;
      expect(profile.xpForNextLevel, 520);

      profile.level = 9;
      expect(profile.xpForNextLevel, 1200);

      profile.level = 15;
      expect(profile.xpForNextLevel, 2700);
    });

    test('addXp triggers level up and returns accurate LevelResult', () {
      final profile = PlayerProfile(level: 0, xp: 0);

      // Add 120 XP -> crosses level 0 target of 100 XP -> reaches Level 1 with 20 overflow XP
      final res = profile.addXp(120);
      expect(res.didLevelUp, isTrue);
      expect(res.newLevel, 1);
      expect(res.overflowXp, 20);
      expect(profile.level, 1);
      expect(profile.xp, 20);
    });

    test('Game mode unlock milestones correspond to small level targets', () {
      expect(GameModes.classic.unlockLevel, 0);
      expect(GameModes.woodoku.unlockLevel, 3);
      expect(GameModes.gravity.unlockLevel, 6);
      expect(GameModes.zen.unlockLevel, 10);
      expect(GameModes.speed.unlockLevel, 15);

      final profile = PlayerProfile(level: 2);
      expect(profile.isModeUnlocked(GameModes.classic.unlockLevel), isTrue);
      expect(profile.isModeUnlocked(GameModes.woodoku.unlockLevel), isFalse);

      profile.level = 3;
      expect(profile.isModeUnlocked(GameModes.woodoku.unlockLevel), isTrue);
      expect(profile.isModeUnlocked(GameModes.gravity.unlockLevel), isFalse);

      profile.level = 6;
      expect(profile.isModeUnlocked(GameModes.gravity.unlockLevel), isTrue);
    });
  });

  group('Proper Scoring System Tests', () {
    test('Placing a piece awards points equal to piece block count', () async {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.classic);

      final piece = BlockPiece(
        shape: const [
          [1, 1],
          [1, 1],
        ],
        colorIndex: 1,
        id: 'test_2x2',
      ); // 4 blocks

      notifier.state = notifier.state!.copyWith(
        availablePieces: [piece, null, null],
      );

      final initialScore = notifier.state!.score;
      await notifier.placePiece(0, 0, 0);

      // Score should increase by 4 placement points
      expect(notifier.state!.score, initialScore + 4);
      expect(notifier.state!.blocksPlaced, 4);
    });

    test('Single row clear awards placement + 10 line points', () async {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.classic);

      final grid = List.generate(
        10,
        (_) => List<int?>.filled(10, null),
      );

      // Fill row 0 cols 0..8 (9 blocks)
      for (int c = 0; c < 9; c++) {
        grid[0][c] = 1;
      }

      final dotPiece = BlockPiece(
        shape: const [
          [1]
        ],
        colorIndex: 1,
        id: 'dot',
      ); // 1 block

      notifier.state = notifier.state!.copyWith(
        grid: grid,
        availablePieces: [dotPiece, null, null],
      );

      await notifier.placePiece(0, 0, 9); // completes row 0

      // Placement (1) + single line clear (10) = 11 pts
      expect(notifier.state!.score, 11);
      expect(notifier.state!.linesCleared, 1);
    });

    test('Double row clear awards placement + 30 multi-line clear bonus points', () async {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.classic);

      final grid = List.generate(
        10,
        (_) => List<int?>.filled(10, null),
      );

      // Fill row 0 and row 1 except col 0
      for (int c = 1; c < 10; c++) {
        grid[0][c] = 1;
        grid[1][c] = 1;
      }

      final dominoV = BlockPiece(
        shape: const [
          [1],
          [1],
        ],
        colorIndex: 2,
        id: 'domino_v',
      ); // 2 blocks

      notifier.state = notifier.state!.copyWith(
        grid: grid,
        availablePieces: [dominoV, null, null],
      );

      // Place domino at row 0, col 0 -> completes both row 0 and row 1!
      await notifier.placePiece(0, 0, 0);

      // Placement (2) + double line clear bonus (30) = 32 pts
      expect(notifier.state!.score, 32);
      expect(notifier.state!.linesCleared, 2);
    });
  });

  group('100-Mark Milestone Tier Tests', () {
    test('ScoreMilestoneConfig generates distinct tiers and styling', () {
      final tier100 = ScoreMilestoneConfig.forMilestone(100);
      expect(tier100.title, 'CENTURY STRIKE!');
      expect(tier100.milestone, 100);

      final tier200 = ScoreMilestoneConfig.forMilestone(200);
      expect(tier200.title, 'DOUBLE CENTURY!');
      expect(tier200.milestone, 200);

      final tier300 = ScoreMilestoneConfig.forMilestone(300);
      expect(tier300.title, 'TRIPLE THREAT!');
      expect(tier300.milestone, 300);

      final tier500 = ScoreMilestoneConfig.forMilestone(500);
      expect(tier500.title, 'HALF THOUSAND!');
      expect(tier500.milestone, 500);

      final tier1000 = ScoreMilestoneConfig.forMilestone(1000);
      expect(tier1000.title, 'GRANDMASTER 1000!');
      expect(tier1000.milestone, 1000);
    });
  });
}
