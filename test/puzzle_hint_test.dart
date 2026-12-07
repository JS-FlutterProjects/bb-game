import 'package:block_streak/models/puzzle_level.dart';
import 'package:block_streak/providers/puzzle_provider.dart';
import 'package:block_streak/utils/block_colors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Puzzle picture patterns', () {
    test('generated patterns are unique, sized, and color-balanced', () async {
      final notifier = PuzzleLevelNotifier();

      for (int levelNumber = 1; levelNumber <= 30; levelNumber++) {
        final level = PuzzleLevelFactory.generateLevel(levelNumber);
        await notifier.startLevel(level);
        final state = notifier.state!;

        expect(state.pattern.cells.length, level.initialBlockCount);
        expect(
          state.pattern.cells.map((cell) => (cell.row, cell.col)).toSet(),
          hasLength(level.initialBlockCount),
        );
        expect(state.matchedCellCount, lessThan(state.pattern.cells.length));
        final restored = PuzzleLevelState.fromJson(state.toJson());
        expect(restored.pattern.toJson(), state.pattern.toJson());

        final targetColors = <int, int>{};
        for (final cell in state.pattern.cells) {
          targetColors[cell.colorIndex] =
              (targetColors[cell.colorIndex] ?? 0) + 1;
        }
        final boardColors = <int, int>{};
        for (final block in state.blocks) {
          boardColors[block.colorIndex] =
              (boardColors[block.colorIndex] ?? 0) + 1;
        }
        expect(boardColors, targetColors);
      }
    });

    test('level patterns cycle through different picture silhouettes', () {
      final names = List.generate(
        5,
        (index) => PuzzlePatternFactory.nameForLevel(index + 1),
      );

      expect(names.toSet(), hasLength(5));
      expect(
        PuzzlePatternFactory.nameForLevel(6),
        PuzzlePatternFactory.nameForLevel(1),
      );
    });
  });

  group('Puzzle hints', () {
    test('suggests a tile move that increases exact pattern matches', () {
      final notifier = PuzzleLevelNotifier();
      final pattern = PuzzlePattern(
        name: 'Heart',
        cells: const [
          PuzzlePatternCell(row: 0, col: 0, colorIndex: 0),
          PuzzlePatternCell(row: 0, col: 1, colorIndex: 1),
        ],
      );
      final blocks = [_block('red', 0, 2, 2), _block('blue', 1, 2, 1)];
      notifier.state = PuzzleLevelState(
        level: PuzzleLevel(
          levelNumber: 1,
          gridSize: 3,
          colorCount: 2,
          fillPercentage: 0.5,
        ),
        pattern: pattern,
        blocks: blocks,
        startTime: DateTime.now(),
      );

      final hint = notifier.getHint();

      expect(hint, isNotNull);
      final suggestion = hint!;
      final block = blocks.singleWhere((item) => item.id == suggestion.$1);
      expect(pattern.colorAt(suggestion.$2, suggestion.$3), block.colorIndex);

      final targetBlock = blocks.where(
        (item) => item.row == suggestion.$2 && item.col == suggestion.$3,
      );
      final movedBlocks = blocks.map((item) {
        if (item.id == block.id) {
          return item.withPosition(suggestion.$2, suggestion.$3);
        }
        if (targetBlock.isNotEmpty && item.id == targetBlock.first.id) {
          return item.withPosition(block.row, block.col);
        }
        return item;
      });
      expect(
        _matchedCells(movedBlocks.toList(), pattern),
        greaterThan(notifier.state!.matchedCellCount),
      );
    });

    test('does not hint after the picture is complete', () {
      final notifier = PuzzleLevelNotifier();
      final pattern = PuzzlePattern(
        name: 'Star',
        cells: const [
          PuzzlePatternCell(row: 0, col: 0, colorIndex: 0),
          PuzzlePatternCell(row: 0, col: 1, colorIndex: 1),
        ],
      );
      notifier.state = PuzzleLevelState(
        level: PuzzleLevel(
          levelNumber: 1,
          gridSize: 3,
          colorCount: 2,
          fillPercentage: 0.5,
        ),
        pattern: pattern,
        blocks: [_block('red', 0, 0, 0), _block('blue', 1, 0, 1)],
        isCompleted: true,
        startTime: DateTime.now(),
      );

      expect(notifier.state!.isPatternSolved, isTrue);
      expect(notifier.getHint(), isNull);
    });
  });

  test('generated score and optional time goals scale with level size', () {
    for (int levelNumber = 1; levelNumber <= 60; levelNumber++) {
      final level = PuzzleLevelFactory.generateLevel(levelNumber);

      expect(level.targetScore, level.initialBlockCount * 10 + 50);
      expect(level.timeTargetSeconds, inInclusiveRange(75, 600));
      if (levelNumber > 1) {
        expect(
          level.timeTargetSeconds,
          greaterThanOrEqualTo(
            PuzzleLevelFactory.generateLevel(levelNumber - 1).timeTargetSeconds,
          ),
        );
      }
    }
  });

  test('puzzle colors remain distinct across supported skins', () {
    const skins = [
      'default',
      'ocean',
      'sunset',
      'forest',
      'royal',
      'neon',
      'wood',
      'gem',
    ];

    for (final skin in skins) {
      final colors = List.generate(
        4,
        (index) => BlockColors.get(index, skinId: skin),
      );
      expect(colors.toSet(), hasLength(4), reason: 'Skin: $skin');
    }
    expect(
      List.generate(
        4,
        (index) => BlockColors.get(index, colorblind: true),
      ).toSet(),
      hasLength(4),
    );

    for (int levelNumber = 1; levelNumber <= 60; levelNumber++) {
      expect(
        PuzzleLevelFactory.generateLevel(levelNumber).colorCount,
        lessThanOrEqualTo(4),
      );
    }
  });
}

PuzzleBlock _block(String id, int color, int row, int col) {
  return PuzzleBlock(id: id, colorIndex: color, row: row, col: col);
}

int _matchedCells(List<PuzzleBlock> blocks, PuzzlePattern pattern) {
  return pattern.cells.where((target) {
    return blocks.any(
      (block) =>
          block.row == target.row &&
          block.col == target.col &&
          block.colorIndex == target.colorIndex,
    );
  }).length;
}
