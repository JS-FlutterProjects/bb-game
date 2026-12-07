import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/puzzle_level.dart';
import 'package:block_streak/providers/puzzle_provider.dart';
import 'package:block_streak/screens/puzzle_game_screen.dart';
import 'package:block_streak/services/storage_service.dart';
import 'package:block_streak/widgets/floating_combo_badge.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService().initialize();
  });

  group('Puzzle Mode Curiosity & Multi-Objective Challenges Tests', () {
    test('Pixel-art patterns generate valid cells and cycle through distinct silhouettes', () {
      const expectedNames = [
        'Heart',
        'Star',
        'Rocket',
        'Flower',
        'Diamond',
      ];

      for (int levelNum = 1; levelNum <= 5; levelNum++) {
        final level = PuzzleLevelFactory.generateLevel(levelNum);
        expect(PuzzlePatternFactory.nameForLevel(levelNum), expectedNames[levelNum - 1]);

        final targetColors = List.generate(
          level.initialBlockCount,
          (i) => i % level.colorCount,
        );
        final pattern = PuzzlePatternFactory.generate(level, targetColors);

        expect(pattern.name, expectedNames[levelNum - 1]);
        expect(pattern.cells.length, level.initialBlockCount);

        for (final cell in pattern.cells) {
          expect(cell.row, inInclusiveRange(0, level.gridRows - 1));
          expect(cell.col, inInclusiveRange(0, level.gridColumns - 1));
          expect(cell.colorIndex, inInclusiveRange(0, level.colorCount - 1));
        }
      }

      // Verify level 6 cycles back to Heart cleanly
      expect(PuzzlePatternFactory.nameForLevel(6), 'Heart');
    });

    test('PuzzleLevel exposes fair move, speed, and color affinity targets', () {
      final level = PuzzleLevelFactory.generateLevel(1);
      expect(level.maxMovesTarget, greaterThan(level.initialBlockCount));
      expect(level.timeTargetSeconds, inInclusiveRange(35, 240));
      expect(level.focusColorIndex, inInclusiveRange(0, level.colorCount - 1));
      expect(level.focusColorName.isNotEmpty, isTrue);
      expect(level.specialTaskName, contains('Affinity'));
      expect(level.specialTaskDescription, contains(level.focusColorName));
    });

    test('3-Star Objective calculations in PuzzleLevelState are transparent and accurate', () {
      final level = PuzzleLevelFactory.generateLevel(1);
      final targetColors = List.generate(
        level.initialBlockCount,
        (i) => i % level.colorCount,
      );
      final pattern = PuzzlePatternFactory.generate(level, targetColors);

      final blocks = pattern.cells.map((c) {
        return PuzzleBlock(
          id: 'b_${c.row}_${c.col}',
          colorIndex: c.colorIndex,
          row: c.row,
          col: c.col,
        );
      }).toList();

      // State 1: Completed within moves and within time -> 3 Stars
      final state3Stars = PuzzleLevelState(
        level: level,
        pattern: pattern,
        blocks: blocks,
        isCompleted: true,
        movesUsed: level.maxMovesTarget - 2,
        startTime: DateTime.now().subtract(const Duration(seconds: 20)),
        endTime: DateTime.now(),
      );
      expect(state3Stars.isMoveTargetMet, isTrue);
      expect(state3Stars.isTimeTargetMet, isTrue);
      expect(state3Stars.calculatedStarRating, 3);

      // State 2: Completed within moves but exceeded time -> 2 Stars
      final state2Stars = PuzzleLevelState(
        level: level,
        pattern: pattern,
        blocks: blocks,
        isCompleted: true,
        movesUsed: level.maxMovesTarget - 1,
        startTime: DateTime.now().subtract(Duration(seconds: level.timeTargetSeconds + 10)),
        endTime: DateTime.now(),
      );
      expect(state2Stars.isMoveTargetMet, isTrue);
      expect(state2Stars.isTimeTargetMet, isFalse);
      expect(state2Stars.calculatedStarRating, 2);

      // State 3: Completed but exceeded both moves and time -> 1 Star
      final state1Star = PuzzleLevelState(
        level: level,
        pattern: pattern,
        blocks: blocks,
        isCompleted: true,
        movesUsed: level.maxMovesTarget + 5,
        startTime: DateTime.now().subtract(Duration(seconds: level.timeTargetSeconds + 30)),
        endTime: DateTime.now(),
      );
      expect(state1Star.isMoveTargetMet, isFalse);
      expect(state1Star.isTimeTargetMet, isFalse);
      expect(state1Star.calculatedStarRating, 1);
    });

    test('Color Affinity Special Task correctly detects when focus color is fully matched', () {
      final level = PuzzleLevelFactory.generateLevel(1);
      final focusColor = level.focusColorIndex;
      final targetColors = List.generate(
        level.initialBlockCount,
        (i) => i % level.colorCount,
      );
      final pattern = PuzzlePatternFactory.generate(level, targetColors);

      // Place matching blocks ONLY for focus color cells, scramble other cells
      final blocks = pattern.cells.map((c) {
        if (c.colorIndex == focusColor) {
          return PuzzleBlock(
            id: 'b_${c.row}_${c.col}',
            colorIndex: c.colorIndex,
            row: c.row,
            col: c.col,
          );
        } else {
          return PuzzleBlock(
            id: 'b_${c.row}_${c.col}',
            colorIndex: (c.colorIndex + 1) % level.colorCount, // mismatched
            row: c.row,
            col: c.col,
          );
        }
      }).toList();

      final state = PuzzleLevelState(
        level: level,
        pattern: pattern,
        blocks: blocks,
        startTime: DateTime.now(),
      );

      expect(state.focusColorTargetCount, greaterThan(0));
      expect(state.focusColorMatchedCount, equals(state.focusColorTargetCount));
      expect(state.isFocusColorFullyMatched, isTrue);
      expect(state.isPatternSolved, isFalse); // rest of pattern is not solved yet
    });

    test('DopamineEvent.puzzleSpecialTask creates celebratory jewel banner', () {
      final event = DopamineEvent.puzzleSpecialTask(taskName: 'Ruby Affinity');
      expect(event.praise, contains('Ruby Affinity COMPLETED!'));
      expect(event.scoreDelta, 50);
      expect(event.icon, Icons.workspace_premium_rounded);
    });

    testWidgets('PuzzleGameScreen renders interactive multi-objective HUD with tasks & timer', (tester) async {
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

      // Mosaic Name Header
      expect(find.textContaining('RESTORE HEART'), findsOneWidget);

      // Move Mastery Task Pill
      expect(find.textContaining('moves'), findsWidgets);

      // Speed Runner Timer Bar Pill
      expect(find.textContaining('left'), findsOneWidget);

      // Color Affinity Special Task Card
      expect(find.textContaining('Affinity'), findsOneWidget);
    });
  });
}
