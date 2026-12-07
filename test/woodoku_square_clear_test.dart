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

  test('GameModes.byId resolves tutorial mode properly', () {
    final mode = GameModes.byId('tutorial');
    expect(mode, equals(GameModes.tutorial));
    expect(mode?.id, 'tutorial');
  });

  test('Woodoku mode defines 3x3 square clearing', () {
    final woodoku = GameModes.woodoku;
    expect(woodoku.clearSquares, isTrue);
    expect(woodoku.squareSize, 3);
  });

  test('Woodoku 3x3 box clear triggers and clears square', () async {
    final notifier = GameNotifier();
    notifier.startGame(GameModes.woodoku);
    expect(notifier.state, isNotNull);

    // Build a grid where the top-left 3x3 (rows 0-2, cols 0-2) is filled except (2, 2)
    final customGrid = List.generate(
      9,
      (_) => List<int?>.filled(9, null),
    );

    // Fill (0,0), (0,1), (0,2)
    customGrid[0][0] = 1;
    customGrid[0][1] = 1;
    customGrid[0][2] = 1;

    // Fill (1,0), (1,1), (1,2)
    customGrid[1][0] = 1;
    customGrid[1][1] = 1;
    customGrid[1][2] = 1;

    // Fill (2,0), (2,1)
    customGrid[2][0] = 1;
    customGrid[2][1] = 1;
    // (2, 2) remains empty for placement!

    final piece = BlockPiece(
      shape: const [
        [1]
      ],
      colorIndex: 1,
      id: 'test_dot',
    );

    notifier.state = notifier.state!.copyWith(
      grid: customGrid,
      availablePieces: [piece, null, null],
    );

    // Place the piece at index 0 at row 2, col 2 to complete the 3x3 square
    await notifier.placePiece(0, 2, 2);

    final finalState = notifier.state!;
    // All 9 cells in the top-left 3x3 block should be cleared to null
    for (int r = 0; r < 3; r++) {
      for (int c = 0; c < 3; c++) {
        expect(
          finalState.grid[r][c],
          isNull,
          reason: 'Cell ($r, $c) should be cleared by 3x3 square clear',
        );
      }
    }

    // Lines cleared count should have recorded 1 clear
    expect(finalState.linesCleared, 1);
    // Score reflects placement point (1) + Woodoku 3x3 square clear bonus (15) = 16
    expect(finalState.score, 16);
  });
}
