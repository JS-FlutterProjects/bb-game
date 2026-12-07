import 'dart:math';

import 'package:block_streak/models/block_piece.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PieceShapes Definitions and Integrity', () {
    test('generateDiverseSet returns 3 pieces for varied fill ratios', () {
      final r = Random(42);
      final low = PieceShapes.generateDiverseSet(r, 3, 8, gridFillRatio: 0.1);
      final high = PieceShapes.generateDiverseSet(Random(99), 3, 8, gridFillRatio: 0.9);
      expect(low.length, 3);
      expect(high.length, 3);
      for (final p in low) {
        expect(p.shape.isNotEmpty, true);
      }
    });

    test('Critical indices are preserved for game engine compatibility (e.g. revive)', () {
      expect(PieceShapes.monominoes.first, equals([[1]]));
      expect(PieceShapes.dominoes.first, equals([[1, 1]]));
      expect(PieceShapes.tetrominoes[1], equals([[1, 1], [1, 1]])); // 2x2 square
    });

    test('Every shape has valid rectangular matrix and correct block count', () {
      for (final entry in PieceShapes.bySize.entries) {
        final expectedSize = entry.key;
        final shapes = entry.value;

        for (final shape in shapes) {
          expect(shape.isNotEmpty, isTrue);
          final width = shape[0].length;
          expect(width, greaterThan(0));

          var count = 0;
          for (final row in shape) {
            expect(row.length, equals(width), reason: 'Row length must be uniform');
            for (final cell in row) {
              expect(cell == 0 || cell == 1, isTrue);
              if (cell == 1) count++;
            }
          }
          expect(count, equals(expectedSize),
              reason: 'Shape must have exactly $expectedSize occupied cells');
        }
      }
    });

    test('Every shape rotates cleanly via rotated()', () {
      for (final shape in PieceShapes.all) {
        final piece = BlockPiece(
          shape: shape,
          colorIndex: 1,
          id: 'test_piece',
        );

        final rotated = piece.rotated();
        expect(rotated.width, equals(piece.height));
        expect(rotated.height, equals(piece.width));
        expect(rotated.blockCount, equals(piece.blockCount));

        // 4 rotations return to original shape
        final r4 = rotated.rotated().rotated().rotated();
        expect(r4.shape, equals(piece.shape));
      }
    });

    test('JSON serialization round-trip works for all shapes', () {
      for (final shape in PieceShapes.all) {
        final piece = BlockPiece(
          shape: shape,
          colorIndex: 2,
          id: 'json_test',
        );
        final json = piece.toJson();
        final decoded = BlockPiece.fromJson(json);
        expect(decoded.shape, equals(piece.shape));
        expect(decoded.colorIndex, equals(piece.colorIndex));
        expect(decoded.id, equals(piece.id));
      }
    });
  });

  group('Responsive Hint Positioning Math', () {
    test('1x1 piece centers directly under touch without 0.5-cell offset', () {
      const cellSize = 40.0;
      const pieceWidth = 1;
      const pieceHeight = 1;

      // User touches exact center of cell (row 3, col 3) => x = 140.0, y = 140.0
      const boardX = 3 * cellSize + cellSize / 2.0; // 140.0
      const boardY = 3 * cellSize + cellSize / 2.0; // 140.0

      final col = ((boardX / cellSize) - pieceWidth / 2.0).round();
      final row = ((boardY / cellSize) - pieceHeight / 2.0).round();

      expect(col, equals(3));
      expect(row, equals(3));
    });

    test('2-block piece aligns centered on boundary when touch is at boundary', () {
      const cellSize = 40.0;
      const pieceWidth = 2; // e.g. horizontal domino

      // User touches boundary between col 2 and col 3 => x = 3.0 * 40 = 120.0
      const boardX = 3.0 * cellSize;

      final col = ((boardX / cellSize) - pieceWidth / 2.0).round();
      expect(col, equals(2)); // Spans col 2 and col 3, centered at x = 120.0
    });

    test('3-block piece aligns center block on touch', () {
      const cellSize = 40.0;
      const pieceWidth = 3; // 3-bar

      // Touch is at center of col 4 => x = 4.5 * 40 = 180.0
      const boardX = 4.5 * cellSize;

      final col = ((boardX / cellSize) - pieceWidth / 2.0).round();
      expect(col, equals(3)); // Spans col 3, 4, 5 (middle is col 4)
    });
  });
}
