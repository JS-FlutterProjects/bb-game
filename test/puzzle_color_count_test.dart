import 'package:block_streak/models/puzzle_level.dart';
import 'package:block_streak/providers/puzzle_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PuzzleLevel color capacity', () {
    test('initialBlockCount always provides a full line per color', () {
      for (int n = 1; n <= 60; n++) {
        final level = PuzzleLevelFactory.generateLevel(n);
        final lines = level.initialBlockCount ~/ level.gridSize;
        expect(
          lines,
          greaterThanOrEqualTo(level.colorCount),
          reason: 'Level $n: lines=$lines colorCount=${level.colorCount}',
        );
        expect(level.initialBlockCount % level.gridSize, 0);
        expect(level.initialBlockCount, lessThanOrEqualTo(level.totalCells));
      }
    });
  });

  group('Puzzle board generation color coverage', () {
    test('startLevel boards always contain exactly colorCount distinct colors',
        () async {
      final notifier = PuzzleLevelNotifier();
      for (int n = 1; n <= 30; n++) {
        final level = PuzzleLevelFactory.generateLevel(n);
        // Multiple regenerations to catch flaky random assignment
        for (int attempt = 0; attempt < 20; attempt++) {
          await notifier.startLevel(level);
          final state = notifier.state!;
          final distinct =
              state.blocks.map((b) => b.colorIndex).toSet();
          expect(
            distinct.length,
            level.colorCount,
            reason:
                'Level $n attempt $attempt: expected ${level.colorCount} '
                'colors, got ${distinct.length} ($distinct)',
          );
          expect(distinct, everyElement(inInclusiveRange(0, level.colorCount - 1)));
        }
      }
    });
  });
}
