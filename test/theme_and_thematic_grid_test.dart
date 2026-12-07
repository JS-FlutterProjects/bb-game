import 'package:flutter_test/flutter_test.dart';
import 'package:block_streak/models/models.dart';
import 'package:block_streak/providers/game_provider.dart';
import 'package:block_streak/utils/game_theme_config.dart';
import 'package:block_streak/utils/thematic_grid_matrix.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Game theme configuration', () {
    test('built-in themes have complete palettes and distinct materials', () {
      expect(GameThemeConfig.builtIn, hasLength(4));
      expect(
        GameThemeConfig.builtIn.map((theme) => theme.blockMaterialType).toSet(),
        hasLength(4),
      );

      for (final theme in GameThemeConfig.builtIn) {
        expect(theme.blockPalette, hasLength(5), reason: theme.name);
        expect(theme.particlePalette, isNotEmpty, reason: theme.name);
        expect(theme.lightCanvas, isNotEmpty, reason: theme.name);
        expect(theme.darkCanvas, isNotEmpty, reason: theme.name);
      }
    });

    test('skin aliases resolve to the matching centralized theme', () {
      expect(GameThemeConfig.forSkin('default'), GameThemeConfig.pastelToybox);
      expect(GameThemeConfig.forSkin('zen_wood'), GameThemeConfig.zenWood);
      expect(GameThemeConfig.forSkin('gem'), GameThemeConfig.royalPrism);
      expect(
        GameThemeConfig.forSkin('celestial'),
        GameThemeConfig.celestialAurora,
      );
    });
  });

  test('ad economy timestamps remain backward-compatible in storage', () {
    final timestamp = DateTime.utc(2025, 1, 2, 3, 4, 5);
    final saved = AdEconomy(
      lastResetDay: '2025-01-02',
      lastFullScreenAdAt: timestamp,
    );

    expect(AdEconomy.decode(saved.encode()).lastFullScreenAdAt, timestamp);
    expect(
      AdEconomy.decode('{"lastResetDay":"2025-01-02"}').lastFullScreenAdAt,
      isNull,
    );
  });

  group('Thematic grid matrix', () {
    test('Shape Garden is the default new-game mode', () {
      expect(GameModes.all.first, GameModes.thematic);
    });

    final cases = <(int, ThematicGridShape)>[
      (1, ThematicGridShape.classicSquare),
      (3, ThematicGridShape.heartSilhouette),
      (6, ThematicGridShape.starConstellation),
      (11, ThematicGridShape.emojiJoy),
      (16, ThematicGridShape.crystalCross),
    ];

    for (final (level, expectedShape) in cases) {
      test('level $level creates the $expectedShape 8x8 layout', () {
        final layout = ThematicGridMatrix.forLevel(level);
        final grid = layout.createGrid();

        expect(layout.shape, expectedShape);
        expect(grid, hasLength(ThematicGridMatrix.rows));
        expect(
          grid.every((row) => row.length == ThematicGridMatrix.columns),
          isTrue,
        );

        for (final (row, col) in layout.obstacleCells) {
          expect(grid[row][col], ThematicGridMatrix.obstacleCell);
        }
        for (var row = 0; row < ThematicGridMatrix.rows; row++) {
          for (var col = 0; col < ThematicGridMatrix.columns; col++) {
            if (!layout.playableCells[row][col]) {
              expect(grid[row][col], ThematicGridMatrix.voidCell);
            }
          }
        }
      });
    }

    test('thematic deals always include a playable piece', () {
      final notifier = GameNotifier();

      for (final level in [1, 3, 6, 11, 16, 25]) {
        notifier.startGame(GameModes.thematic, playerLevel: level);
        final game = notifier.state!;

        expect(game.availablePieces, hasLength(3));
        expect(game.availablePieces.whereType<BlockPiece>(), hasLength(3));
        expect(game.hasValidMoves(), isTrue, reason: 'level $level');
      }
    });

    test('clearing a silhouette row preserves void cells', () async {
      final grid = ThematicGridMatrix.forLevel(3).createGrid();
      for (var col = 3; col <= 5; col++) {
        grid[0][col] = 0;
      }
      final notifier = GameNotifier()
        ..state = GameState(
          mode: GameModes.thematic,
          grid: grid,
          availablePieces: [
            BlockPiece(
              shape: const [
                [1],
              ],
              colorIndex: 0,
              id: 'test_monomino',
            ),
            null,
            null,
          ],
        );

      await notifier.placePiece(0, 0, 2);

      final result = notifier.state!;
      expect(result.linesCleared, 1);
      // 1 point for 1x1 block placement + 10 points for single line clear
      expect(result.score, 11);
      expect(result.grid[0][0], ThematicGridMatrix.voidCell);
      expect(result.grid[0][1], ThematicGridMatrix.voidCell);
      expect(result.grid[0][6], ThematicGridMatrix.voidCell);
      expect(result.grid[0][7], ThematicGridMatrix.voidCell);
      expect(result.grid[0].sublist(2, 6), everyElement(isNull));
    });

    test('clearing a row shatters obstacles and awards their bonus', () async {
      final grid = ThematicGridMatrix.forLevel(3).createGrid();
      for (var col = 0; col < ThematicGridMatrix.columns; col++) {
        if (grid[3][col] == null && col != 2) grid[3][col] = 0;
      }
      final notifier = GameNotifier()
        ..state = GameState(
          mode: GameModes.thematic,
          grid: grid,
          availablePieces: [
            BlockPiece(
              shape: const [
                [1],
              ],
              colorIndex: 0,
              id: 'test_obstacle_clear',
            ),
            null,
            null,
          ],
        );

      await notifier.placePiece(0, 3, 2);

      // 1 point for 1x1 block placement + 10 line clear + 20 obstacle shatter bonus
      expect(notifier.state!.score, 31);
      expect(notifier.state!.grid[3], everyElement(isNull));
    });
  });
}
