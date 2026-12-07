import 'dart:math';
import 'package:flutter/material.dart';

/// Represents a single block piece (polyomino) in the game
@immutable
class BlockPiece {
  final List<List<int>> shape;
  final int colorIndex;
  final String id;
  final bool isSpecial; // For bomb blocks or special pieces
  final String? specialType; // 'bomb', 'laser', etc.

  const BlockPiece({
    required this.shape,
    required this.colorIndex,
    required this.id,
    this.isSpecial = false,
    this.specialType,
  });

  int get width => shape.isEmpty ? 0 : shape[0].length;
  int get height => shape.length;

  /// Get occupied cells as points relative to top-left
  List<Point<int>> get occupiedCells {
    final cells = <Point<int>>[];
    for (int r = 0; r < shape.length; r++) {
      for (int c = 0; c < shape[r].length; c++) {
        if (shape[r][c] == 1) {
          cells.add(Point(r, c));
        }
      }
    }
    return cells;
  }

  /// Count total blocks in this piece
  int get blockCount {
    return shape.fold<int>(
      0,
      (sum, row) => sum + row.fold(0, (s, cell) => s + cell),
    );
  }

  /// Create a rotated version of this piece (90 degrees clockwise)
  BlockPiece rotated() {
    if (shape.isEmpty) return this;

    final newShape = List.generate(
      width,
      (r) => List.generate(height, (c) => 0),
    );

    for (int r = 0; r < height; r++) {
      for (int c = 0; c < width; c++) {
        if (shape[r][c] == 1) {
          newShape[c][height - 1 - r] = 1;
        }
      }
    }

    return BlockPiece(
      shape: newShape,
      colorIndex: colorIndex,
      id: '${id}_rotated',
      isSpecial: isSpecial,
      specialType: specialType,
    );
  }

  /// Create a copy with different color
  BlockPiece withColor(int newColorIndex) {
    return BlockPiece(
      shape: shape,
      colorIndex: newColorIndex,
      id: id,
      isSpecial: isSpecial,
      specialType: specialType,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BlockPiece &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() =>
      'BlockPiece(id: $id, size: ${width}x$height, blocks: $blockCount)';

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
        'shape': shape,
        'colorIndex': colorIndex,
        'id': id,
        'isSpecial': isSpecial,
        'specialType': specialType,
      };

  /// Create from JSON
  factory BlockPiece.fromJson(Map<String, dynamic> json) {
    return BlockPiece(
      shape: (json['shape'] as List<dynamic>).map((row) {
        return (row as List<dynamic>).map((cell) => cell as int).toList();
      }).toList(),
      colorIndex: json['colorIndex'] as int,
      id: json['id'] as String,
      isSpecial: json['isSpecial'] as bool? ?? false,
      specialType: json['specialType'] as String?,
    );
  }
}

/// All available piece shapes organized by block count
class PieceShapes {
  // Single block (monomino)
  static final List<List<List<int>>> monominoes = [
    [[1]],
  ];

  // Domino (2 blocks)
  static final List<List<List<int>>> dominoes = [
    [[1, 1]], // Horizontal
    [[1], [1]], // Vertical
    [[1, 0], [0, 1]], // Diagonal step
    [[0, 1], [1, 0]], // Diagonal step reverse
  ];

  // Trominoes (3 blocks)
  static final List<List<List<int>>> trominoes = [
    [[1, 1, 1]], // I-tromino horizontal (index 0 preserved)
    [[1, 1], [1, 0]], // L-tromino top-left (index 1 preserved)
    [[1, 0], [1, 1]], // J-tromino bottom-left (index 2 preserved)
    [[1], [1], [1]], // I-tromino vertical
    [[1, 1], [0, 1]], // L-tromino top-right
    [[0, 1], [1, 1]], // L-tromino bottom-right
    [[1, 0, 0], [0, 1, 0], [0, 0, 1]], // Diagonal 3-step
    [[0, 0, 1], [0, 1, 0], [1, 0, 0]], // Diagonal 3-step reverse
  ];

  // Tetrominoes (4 blocks)
  static final List<List<List<int>>> tetrominoes = [
    [[1, 1, 1, 1]], // I-tetromino horizontal (index 0 preserved)
    [[1, 1], [1, 1]], // O-tetromino square (index 1 preserved for revive())
    [[1, 1, 1], [0, 1, 0]], // T-tetromino down (index 2 preserved)
    [[1, 1, 1], [1, 0, 0]], // L-tetromino horizontal (index 3 preserved)
    [[1, 1, 1], [0, 0, 1]], // J-tetromino horizontal (index 4 preserved)
    [[0, 1, 1], [1, 1, 0]], // S-tetromino horizontal (index 5 preserved)
    [[1, 1, 0], [0, 1, 1]], // Z-tetromino horizontal (index 6 preserved)
    [[1], [1], [1], [1]], // I-tetromino vertical
    [[0, 1, 0], [1, 1, 1]], // T-tetromino up
    [[1, 0], [1, 1], [1, 0]], // T-tetromino right
    [[0, 1], [1, 1], [0, 1]], // T-tetromino left
    [[1, 0], [1, 0], [1, 1]], // Tall L-tetromino
    [[0, 1], [0, 1], [1, 1]], // Tall J-tetromino
    [[1, 1], [1, 0], [1, 0]], // Tall inverted L-tetromino
    [[1, 1], [0, 1], [0, 1]], // Tall inverted J-tetromino
    [[1, 0, 0], [1, 1, 1]], // Inverted L-tetromino horizontal
    [[0, 0, 1], [1, 1, 1]], // Inverted J-tetromino horizontal
    [[1, 0], [1, 1], [0, 1]], // S-tetromino vertical
    [[0, 1], [1, 1], [1, 0]], // Z-tetromino vertical
    [[0, 1, 0], [1, 0, 1], [0, 1, 0]], // Diamond ring 4-tetromino
    [[1, 0], [0, 1], [1, 0], [0, 1]], // Double step Z-ladder vertical
    [[1, 0, 1, 0], [0, 1, 0, 1]], // Double step Z-ladder horizontal
    [[1, 1, 0], [0, 1, 0], [0, 0, 1]], // Corner anchor
    [[0, 1, 1], [0, 1, 0], [1, 0, 0]], // Mirrored corner anchor
  ];

  // Pentominoes (5 blocks)
  static final List<List<List<int>>> pentominoes = [
    [[1, 1, 1, 1, 1]], // I-pentomino horizontal (index 0 preserved)
    [[1, 1, 1], [1, 1, 0]], // P-pentomino (index 1 preserved)
    [[1, 1, 1], [0, 1, 1]], // Q-pentomino (index 2 preserved)
    [[0, 1, 0], [1, 1, 1], [0, 1, 0]], // X-pentomino / cross (index 3 preserved)
    [[1, 1, 1, 1], [0, 1, 0, 0]], // L-pentomino (index 4 preserved)
    [[1, 1, 1], [1, 0, 0], [1, 0, 0]], // Extended L corner (index 5 preserved)
    [[1], [1], [1], [1], [1]], // I-pentomino vertical
    [[1, 0, 1], [1, 1, 1]], // U-pentomino
    [[1, 1, 1], [1, 0, 1]], // Inverted U-pentomino
    [[1, 1], [1, 0], [1, 1]], // C-pentomino / U left
    [[1, 1], [0, 1], [1, 1]], // C-pentomino / U right
    [[1, 0, 0], [1, 0, 0], [1, 1, 1]], // V-pentomino / 3x3 big corner
    [[0, 0, 1], [0, 0, 1], [1, 1, 1]], // Mirrored 3x3 big corner
    [[1, 1, 1], [1, 0, 0], [1, 0, 0]], // Top-left 3x3 big corner
    [[1, 1, 1], [0, 0, 1], [0, 0, 1]], // Top-right 3x3 big corner
    [[1, 1, 1], [0, 1, 0], [0, 1, 0]], // T-pentomino down
    [[0, 1, 0], [0, 1, 0], [1, 1, 1]], // T-pentomino up
    [[1, 0, 0], [1, 1, 0], [0, 1, 1]], // W-pentomino
    [[0, 0, 1], [0, 1, 1], [1, 1, 0]], // Mirrored W-pentomino
    [[1, 1, 0], [0, 1, 0], [0, 1, 1]], // Z-pentomino
    [[0, 1, 1], [0, 1, 0], [1, 1, 0]], // S-pentomino
    [[1, 1, 0], [1, 1, 1]], // b-pentomino
    [[0, 1, 1], [1, 1, 1]], // d-pentomino
    [[1, 1], [1, 1], [1, 0]], // Boot left (3x2)
    [[1, 1], [1, 1], [0, 1]], // Boot right (3x2)
    [[1, 0], [1, 1], [1, 1]], // Inverted boot left (3x2)
    [[0, 1], [1, 1], [1, 1]], // Inverted boot right (3x2)
    [[1, 0, 0], [1, 1, 0], [0, 1, 1]], // Staircase 3-tier (5 blocks)
    [[0, 0, 1], [0, 1, 1], [1, 1, 0]], // Reverse staircase 3-tier (5 blocks)
    [[1, 1, 0], [0, 1, 0], [0, 1, 1]], // S-link pentomino
  ];

  // Hexominoes (6 blocks) - exciting shapes for satisfying clears
  static final List<List<List<int>>> hexominoes = [
    [[1, 1, 1], [1, 1, 1]], // 2x3 block horizontal
    [[1, 1], [1, 1], [1, 1]], // 3x2 block vertical
    [[1, 0, 0], [1, 1, 0], [1, 1, 1]], // 3-step stairs pyramid
    [[0, 0, 1], [0, 1, 1], [1, 1, 1]], // Mirrored 3-step stairs
    [[1, 1, 1], [1, 1, 0], [1, 0, 0]], // Inverted 3-step stairs
    [[1, 1, 1], [0, 1, 1], [0, 0, 1]], // Inverted mirrored 3-step stairs
    [[0, 1, 0], [1, 1, 1], [0, 1, 0], [0, 1, 0]], // Long-stem cross / sword
    [[1, 1], [1, 0], [1, 0], [1, 1]], // Tall C-bracket
    [[1, 1], [0, 1], [0, 1], [1, 1]], // Mirrored tall C-bracket
    [[1, 0, 0, 1], [1, 1, 1, 1]], // Wide U-trough
    [[1, 1, 1, 1], [1, 0, 0, 1]], // Inverted wide U-trough
  ];

  // Combine all by difficulty/size
  static final List<List<List<int>>> all = [
    ...monominoes,
    ...dominoes,
    ...trominoes,
    ...tetrominoes,
    ...pentominoes,
    ...hexominoes,
  ];

  // Shapes categorized by block count for balanced generation
  static final Map<int, List<List<List<int>>>> bySize = {
    1: monominoes,
    2: dominoes,
    3: trominoes,
    4: tetrominoes,
    5: pentominoes,
    6: hexominoes,
  };

  /// Generate a random piece
  static BlockPiece random(Random random, int colorCount) {
    final shape = all[random.nextInt(all.length)];
    return BlockPiece(
      shape: shape,
      colorIndex: random.nextInt(colorCount),
      id: 'piece_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(10000)}',
    );
  }

  /// Generate a diverse set of pieces ensuring variety in size
  static List<BlockPiece> generateDiverseSet(
    Random random,
    int count,
    int colorCount, {
    int maxSize = 5,
    double gridFillRatio = 0.35,
  }) {
    final pieces = <BlockPiece>[];
    final usedIndices = <int>{};

    // Available sizes up to max
    final availableSizes = bySize.keys.where((s) => s <= maxSize).toList();

    for (int i = 0; i < count; i++) {
      int shapeIndex;
      int attempts = 0;

      do {
        // Weight smaller pieces more heavily for better gameplay
        final stress = gridFillRatio.clamp(0.0, 1.0);
        final sizeWeights = availableSizes.map((size) {
          var weight = size <= 2
              ? 5
              : size <= 4
                  ? 4
                  : size == 5
                      ? 2
                      : 1;
          if (stress > 0.52) {
            if (size <= 3) weight += 5;
            if (size == 5) weight = max(1, (weight * 0.45).floor());
            if (size >= 6) weight = 0; // Prevent large 6-blocks during high board stress
          } else if (stress < 0.22) {
            if (size >= 4) weight += 3;
            if (size <= 2) weight = max(2, (weight * 0.85).floor());
          }
          return MapEntry(size, weight);
        }).toList();

        final totalWeight = sizeWeights.fold(0, (sum, e) => sum + e.value);
        var targetWeight = random.nextInt(totalWeight);
        var selectedSize = availableSizes.first;

        for (final entry in sizeWeights) {
          targetWeight -= entry.value;
          if (targetWeight < 0) {
            selectedSize = entry.key;
            break;
          }
        }

        final candidates = bySize[selectedSize]!;
        shapeIndex = all.indexOf(candidates[random.nextInt(candidates.length)]);
        attempts++;
      } while (usedIndices.contains(shapeIndex) && attempts < 10);

      usedIndices.add(shapeIndex);
      final colorIndex = random.nextInt(colorCount);

      pieces.add(BlockPiece(
        shape: all[shapeIndex],
        colorIndex: colorIndex,
        id: 'piece_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(10000)}_$i',
      ));
    }

    return pieces;
  }

  /// Generate a bomb piece (special)
  static BlockPiece createBomb(Random random, int colorCount) {
    return BlockPiece(
      shape: [[1]],
      colorIndex: random.nextInt(colorCount),
      id: 'bomb_${DateTime.now().millisecondsSinceEpoch}',
      isSpecial: true,
      specialType: 'bomb',
    );
  }
}

/// Position on the grid
@immutable
class GridPosition {
  final int row;
  final int col;

  const GridPosition(this.row, this.col);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPosition &&
          runtimeType == other.runtimeType &&
          row == other.row &&
          col == other.col;

  @override
  int get hashCode => row.hashCode ^ col.hashCode;

  @override
  String toString() => 'GridPosition($row, $col)';
}
