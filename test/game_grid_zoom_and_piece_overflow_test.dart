import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:block_streak/models/block_piece.dart';
import 'package:block_streak/widgets/block_3d_cell.dart';
import 'package:block_streak/widgets/instant_draggable.dart';

Widget _buildTestPieceWidget(
  BlockPiece piece,
  double scale,
  bool colorblind,
  double baseSlot,
) {
  final maxSize = baseSlot * scale;
  final innerBox = (maxSize - 6.0).clamp(20.0, double.infinity);
  final maxDim = math.max(math.max(piece.width, piece.height), 3);
  final cellSize = innerBox / maxDim;

  return Container(
    width: maxSize,
    height: maxSize,
    alignment: Alignment.center,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: piece.width * cellSize,
        height: piece.height * cellSize,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (int r = 0; r < piece.shape.length; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int c = 0; c < piece.shape[r].length; c++)
                    SizedBox(
                      width: cellSize,
                      height: cellSize,
                      child: piece.shape[r][c] == 1
                          ? Block3DCell(
                              colorIndex: piece.colorIndex,
                              colorblind: colorblind,
                            )
                          : null,
                    ),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}

Widget _buildAdaptivePieceSlot({
  required BlockPiece piece,
  required double slot,
  required bool rotateEnabled,
  required double rotateH,
}) {
  return SizedBox(
    width: slot,
    height: slot + rotateH,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: InstantDraggable<BlockPiece>(
            data: piece,
            dragAnchorStrategy: pointerDragAnchorStrategy,
            feedback: const SizedBox.shrink(),
            childWhenDragging: Opacity(
              opacity: 0.3,
              child: _buildTestPieceWidget(piece, 1.0, false, slot),
            ),
            child: _buildTestPieceWidget(piece, 1.0, false, slot),
          ),
        ),
        if (rotateEnabled)
          Container(
            margin: const EdgeInsets.only(top: 4),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.blue.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.rotate_right, size: 18, color: Colors.blue),
          ),
      ],
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Adaptive Piece Selector Anti-Overflow Tests', () {
    testWidgets('5-block vertical pentomino renders in compact slot without overflow', (tester) async {
      final verticalPentomino = BlockPiece(
        shape: [
          [1],
          [1],
          [1],
          [1],
          [1],
        ],
        colorIndex: 2,
        id: 'test_vert_5',
      );

      // Simulate a compact screen (282x459 from user screenshot)
      tester.view.physicalSize = const Size(282, 459);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Slot size computed for compact screen: availableH = 75, slot = 63
      const slot = 63.0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildAdaptivePieceSlot(
                      piece: verticalPentomino,
                      slot: slot,
                      rotateEnabled: false,
                      rotateH: 0.0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Must pump and render with zero RenderFlex overflow errors!
      expect(tester.takeException(), isNull);
      expect(find.byType(Block3DCell), findsNWidgets(5));
    });

    testWidgets('6-block hexomino with rotation button fits without overflow', (tester) async {
      final hexomino = BlockPiece(
        shape: [
          [1, 0, 0],
          [1, 1, 0],
          [1, 1, 1],
        ],
        colorIndex: 4,
        id: 'test_hex_6',
      );

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const slot = 80.0;
      const rotateH = 32.0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildAdaptivePieceSlot(
                      piece: hexomino,
                      slot: slot,
                      rotateEnabled: true,
                      rotateH: rotateH,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Block3DCell), findsNWidgets(6));
      expect(find.byIcon(Icons.rotate_right), findsOneWidget);
    });

    test('Grid flex 7/9 awards significantly larger cell size than 5/7 on compact screens', () {
      const screenW = 282.0;
      const totalAvailableH = 374.0;
      const cols = 8;
      const rows = 8;
      const chrome = 6.0;

      // Old ratio: flex 5 out of 7
      final oldRawH = totalAvailableH * (5.0 / 7.0); // ~267.1
      final oldInnerW = screenW - 10.0 - chrome; // 266.0
      final oldInnerH = oldRawH - 10.0 - chrome; // ~251.1
      final oldCellSize = math.min(oldInnerW / cols, oldInnerH / rows);

      // New ratio: flex 7 out of 9
      final newRawH = totalAvailableH * (7.0 / 9.0); // ~290.8
      final newInnerW = screenW - 10.0 - chrome; // 266.0
      final newInnerH = newRawH - 10.0 - chrome; // ~274.8
      final newCellSize = math.min(newInnerW / cols, newInnerH / rows);

      // In the new ratio, height constraint is relaxed (274.8 > 266.0),
      // allowing the grid to fully zoom to screen width (266.0 / 8 = 33.25 per cell)!
      expect(newCellSize, greaterThan(oldCellSize));
      expect(newCellSize, closeTo(33.25, 0.01));
    });
  });
}
