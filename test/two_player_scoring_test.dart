import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/two_player_provider.dart';
import 'package:block_streak/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.initialize();
  });

  test('TwoPlayerNotifier starts game with alternating turns and correct maxTurns', () {
    final notifier = TwoPlayerNotifier();
    notifier.startTwoPlayerGame(GameModes.classic, maxTurns: 10);

    final state = notifier.state!;
    expect(state.currentPlayer, 1);
    expect(state.maxTurns, 10);
    expect(state.turnCount, 0);
    expect(state.player1Score, 0);
    expect(state.player2Score, 0);
  });

  test('TwoPlayerNotifier tracks blocksPlaced, turns, and line clearing scores', () async {
    final notifier = TwoPlayerNotifier();
    notifier.startTwoPlayerGame(GameModes.classic, maxTurns: 10);

    final piece = BlockPiece(
      shape: const [
        [1]
      ],
      colorIndex: 2,
      id: 'p1_dot',
    );

    notifier.state = notifier.state!.copyWith(
      availablePieces: [piece, null, null],
    );

    await notifier.placePiece(0, 0, 0);

    final afterP1 = notifier.state!;
    expect(afterP1.player1BlocksPlaced, 1);
    expect(afterP1.currentPlayer, 2); // Switched to Player 2
    expect(afterP1.turnCount, 1);

    // Player 2 plays a 2-block line piece
    final p2Piece = BlockPiece(
      shape: const [
        [1, 1]
      ],
      colorIndex: 3,
      id: 'p2_line',
    );

    notifier.state = notifier.state!.copyWith(
      availablePieces: [p2Piece, null, null],
    );

    await notifier.placePiece(0, 1, 0);

    final afterP2 = notifier.state!;
    expect(afterP2.player2BlocksPlaced, 2); // 2 cells placed
    expect(afterP2.currentPlayer, 1); // Switched back to Player 1
    expect(afterP2.turnCount, 1); // Round 1 completed by P2

    // Now test line clear score: Player 1 completes a full row
    final rows = afterP2.mode.gridRows;
    final cols = afterP2.mode.gridColumns;
    final grid = List.generate(rows, (r) => List<int?>.from(afterP2.grid[r]));
    for (int c = 0; c < cols - 1; c++) {
      grid[5][c] = 1;
    }

    final p1ClearPiece = BlockPiece(
      shape: const [
        [1]
      ],
      colorIndex: 1,
      id: 'p1_finisher',
    );

    notifier.state = afterP2.copyWith(
      grid: grid,
      availablePieces: [p1ClearPiece, null, null],
    );

    // Place block at (5, cols - 1) to clear row 5
    await notifier.placePiece(0, 5, cols - 1);

    final afterClear = notifier.state!;
    expect(afterClear.player1LinesCleared, 1);
    expect(afterClear.player1Score, 10); // +10 for clearing 1 line
    expect(afterClear.player1Combos, 1); // First combo
    expect(afterClear.currentPlayer, 2); // Switched to Player 2
  });
}
