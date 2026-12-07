import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/puzzle_level.dart';
import 'package:block_streak/screens/puzzle_game_screen.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:block_streak/widgets/block_3d_cell.dart';
import 'package:block_streak/widgets/floating_combo_badge.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().initialize();
  });

  group('Puzzle Mode Ghost Hints & Achievement Animations Tests', () {
    testWidgets('Renders ghost hint underlay and objective card correctly', (tester) async {
      final level = PuzzleLevelFactory.generateLevel(1);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: PuzzleGameScreen(level: level),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(PuzzleGameScreen), findsOneWidget);
      expect(find.textContaining('RESTORE'), findsOneWidget);
      expect(find.byType(Block3DCell), findsWidgets);
    });

    test('DopamineEvent.puzzleNearGoal produces distinct urgent tiers', () {
      final finalPiece = DopamineEvent.puzzleNearGoal(
        remaining: 1,
        matchedCount: 7,
        total: 8,
      );
      expect(finalPiece.praise, contains('FINAL PIECE'));
      expect(finalPiece.icon, Icons.local_fire_department_rounded);

      final twoLeft = DopamineEvent.puzzleNearGoal(
        remaining: 2,
        matchedCount: 6,
        total: 8,
      );
      expect(twoLeft.praise, contains('ALMOST THERE'));
      expect(twoLeft.icon, Icons.whatshot_rounded);

      final threeLeft = DopamineEvent.puzzleNearGoal(
        remaining: 3,
        matchedCount: 5,
        total: 8,
      );
      expect(threeLeft.praise, contains('NEAR THE GOAL'));
      expect(threeLeft.icon, Icons.track_changes_rounded);
    });

    test('DopamineEvent.puzzleMatch formats matched tile ratio', () {
      final match = DopamineEvent.puzzleMatch(matchedCount: 4, total: 10);
      expect(match.praise, 'TILE MATCHED! ✨ (4/10)');
      expect(match.scoreDelta, 10);
      expect(match.icon, Icons.check_circle_rounded);
    });

    test('DopamineEvent.puzzleSolved creates celebration event', () {
      final solved = DopamineEvent.puzzleSolved();
      expect(solved.praise, contains('MASTERPIECE RESTORED'));
      expect(solved.scoreDelta, 50);
      expect(solved.icon, Icons.emoji_events_rounded);
    });
  });
}
