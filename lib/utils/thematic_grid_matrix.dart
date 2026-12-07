enum ThematicGridShape {
  classicSquare,
  heartSilhouette,
  starConstellation,
  emojiJoy,
  crystalCross,
}

class ThematicGridLayout {
  final ThematicGridShape shape;
  final List<List<bool>> playableCells;
  final Set<(int, int)> obstacleCells;

  const ThematicGridLayout({
    required this.shape,
    required this.playableCells,
    required this.obstacleCells,
  });

  List<List<int?>> createGrid() {
    return List.generate(
      playableCells.length,
      (row) => List.generate(playableCells[row].length, (col) {
        if (!playableCells[row][col]) return ThematicGridMatrix.voidCell;
        if (obstacleCells.contains((row, col))) {
          return ThematicGridMatrix.obstacleCell;
        }
        return null;
      }),
    );
  }
}

/// Shape-aware occupancy for the optional 8x8 thematic game mode.
abstract final class ThematicGridMatrix {
  static const int rows = 8;
  static const int columns = 8;
  static const int voidCell = -1;
  static const int obstacleCell = -2;

  static ThematicGridLayout forLevel(int level) {
    if (level <= 2) {
      return _layout(ThematicGridShape.classicSquare, const [
        '########',
        '########',
        '########',
        '########',
        '########',
        '########',
        '########',
        '########',
      ]);
    }
    if (level <= 5) {
      return _layout(
        ThematicGridShape.heartSilhouette,
        const [
          '..####..',
          '.######.',
          '########',
          '########',
          '.######.',
          '..####..',
          '...##...',
          '....#...',
        ],
        obstacles: const {(3, 3), (3, 4)},
      );
    }
    if (level <= 10) {
      return _layout(
        ThematicGridShape.starConstellation,
        const [
          '...##...',
          '...##...',
          '..####..',
          '########',
          '########',
          '..####..',
          '...##...',
          '...##...',
        ],
        obstacles: const {(3, 0), (3, 7), (4, 0), (4, 7)},
      );
    }
    if (level <= 15) {
      return _layout(
        ThematicGridShape.emojiJoy,
        const [
          '..####..',
          '.######.',
          '########',
          '########',
          '########',
          '########',
          '.######.',
          '..####..',
        ],
        obstacles: const {(2, 2), (2, 5), (5, 2), (5, 5), (6, 3), (6, 4)},
      );
    }
    return _layout(
      ThematicGridShape.crystalCross,
      const [
        '...##...',
        '...##...',
        '...##...',
        '########',
        '########',
        '...##...',
        '...##...',
        '...##...',
      ],
      obstacles: const {(0, 3), (0, 4), (7, 3), (7, 4)},
    );
  }

  static ThematicGridLayout _layout(
    ThematicGridShape shape,
    List<String> rows, {
    Set<(int, int)> obstacles = const {},
  }) {
    if (rows.length != ThematicGridMatrix.rows ||
        rows.any((row) => row.length != ThematicGridMatrix.columns)) {
      throw StateError('Thematic grid shapes must be 8x8.');
    }
    final playable = rows
        .map((row) => row.split('').map((cell) => cell == '#').toList())
        .toList(growable: false);
    for (final (row, col) in obstacles) {
      if (row < 0 ||
          row >= ThematicGridMatrix.rows ||
          col < 0 ||
          col >= ThematicGridMatrix.columns ||
          !playable[row][col]) {
        throw StateError('Thematic obstacles must occupy playable cells.');
      }
    }
    return ThematicGridLayout(
      shape: shape,
      playableCells: playable,
      obstacleCells: Set.unmodifiable(obstacles),
    );
  }
}
