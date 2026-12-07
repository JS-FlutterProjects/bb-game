import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/game_provider.dart';
import 'package:block_streak/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
  });

  group('Game Modes Realization & Mechanics Tests', () {
    test('Wood Block mode has 9x9 grid, 3x3 square clearing, and default wood skin', () {
      final woodoku = GameModes.woodoku;
      expect(woodoku.gridColumns, 9);
      expect(woodoku.gridRows, 9);
      expect(woodoku.clearSquares, isTrue);
      expect(woodoku.squareSize, 3);
      expect(woodoku.defaultSkin, 'wood');
    });

    test('Speed Blast mode has 60s timer and tap-to-rotate enabled', () {
      final speed = GameModes.speed;
      expect(speed.timeLimit, 60);
      expect(speed.rotatePieces, isTrue);
    });

    test('Gravity Drop mode has 8x12 grid and hasGravity enabled', () {
      final gravity = GameModes.gravity;
      expect(gravity.gridColumns, 8);
      expect(gravity.gridRows, 12);
      expect(gravity.hasGravity, isTrue);
      expect(gravity.clearRows, isTrue);
      expect(gravity.clearColumns, isFalse);
    });

    test('Gravity Drop: pieces fall to the bottom of each column upon placement', () async {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.gravity);
      expect(notifier.state, isNotNull);

      // Create an empty 8x12 grid
      final emptyGrid = List.generate(
        12,
        (_) => List<int?>.filled(8, null),
      );

      final piece = BlockPiece(
        shape: const [
          [1],
          [1],
        ],
        colorIndex: 2,
        id: 'test_domino_v',
      );

      notifier.state = notifier.state!.copyWith(
        grid: emptyGrid,
        availablePieces: [piece, null, null],
      );

      // Place vertical 2-block piece at row 0, col 3 (top of board)
      await notifier.placePiece(0, 0, 3);

      final finalState = notifier.state!;
      // Because gravity pulls blocks downward, the 2 blocks must fall to rows 10 and 11 in col 3!
      expect(finalState.grid[11][3], isNotNull);
      expect(finalState.grid[10][3], isNotNull);
      expect(finalState.grid[0][3], isNull);
      expect(finalState.grid[1][3], isNull);
    });

    test('Gravity Drop: full bottom row clears and blocks above fall into vacated row', () async {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.gravity);

      // Setup 8x12 grid:
      // Row 11 has 7 blocks filled (cols 0-6), col 7 is empty.
      // Row 10 has 1 block at col 7.
      final customGrid = List.generate(
        12,
        (_) => List<int?>.filled(8, null),
      );

      for (int c = 0; c < 7; c++) {
        customGrid[11][c] = 1;
      }
      customGrid[10][7] = 2; // Floating block above the gap

      final dotPiece = BlockPiece(
        shape: const [
          [1]
        ],
        colorIndex: 3,
        id: 'test_dot',
      );

      notifier.state = notifier.state!.copyWith(
        grid: customGrid,
        availablePieces: [dotPiece, null, null],
      );

      // Place dot in col 7 (top row) -> falls to row 11 col 7 -> completes row 11!
      // Row 11 clears, then the block at row 10 col 7 drops down to row 11 col 7!
      await notifier.placePiece(0, 0, 7);

      final finalState = notifier.state!;
      expect(finalState.linesCleared, 1);
      // The block at row 10 col 7 fell down to row 11 col 7
      expect(finalState.grid[11][7], isNotNull);
      // Row 10 is now completely empty
      expect(finalState.grid[10].every((cell) => cell == null), isTrue);
    });

    test('Gravity Drop: hammer on bottom block causes blocks above it to drop', () async {
      final notifier = GameNotifier();
      notifier.startGame(GameModes.gravity);

      final customGrid = List.generate(
        12,
        (_) => List<int?>.filled(8, null),
      );

      customGrid[11][2] = 1; // bottom block
      customGrid[10][2] = 2; // block above

      notifier.state = notifier.state!.copyWith(grid: customGrid);

      // Use hammer on bottom block (11, 2)
      await notifier.useHammer(11, 2);

      final finalState = notifier.state!;
      // Block that was at (10, 2) has dropped to (11, 2)
      expect(finalState.grid[11][2], equals(2));
      expect(finalState.grid[10][2], isNull);
    });
  });
}
