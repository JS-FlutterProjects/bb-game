import 'dart:math';
import 'package:flutter/material.dart';

/// Represents a puzzle level configuration
@immutable
class PuzzleLevel {
  final int levelNumber;
  final int gridSize; // Square grid (e.g., 10 for 10x10)
  final int colorCount; // Number of different colors
  final double fillPercentage; // How full the grid starts (0.4 to 0.7)
  final int targetScore;
  final bool allowDiagonalMoves; // Whether diagonal swaps are allowed

  const PuzzleLevel({
    required this.levelNumber,
    required this.gridSize,
    required this.colorCount,
    required this.fillPercentage,
    this.targetScore = 100,
    this.allowDiagonalMoves = false,
  });

  /// Get grid dimensions (rows and columns)
  int get gridRows => gridSize;
  int get gridColumns => gridSize;

  /// Total cells on the grid
  int get totalCells => gridSize * gridSize;

  /// Number of blocks to place initially
  int get initialBlockCount {
    return _calculateInitialBlockCount(gridSize, colorCount, fillPercentage);
  }

  /// Target move budget for 2-Star Move Mastery
  int get maxMovesTarget {
    return (initialBlockCount * 1.35).ceil() + 3;
  }

  /// Target speed in seconds for 3-Star Speed Runner
  int get timeTargetSeconds =>
      (75 + (levelNumber - 1) * 15).clamp(75, 600).toInt();

  /// Priority color index for the special pattern task
  int get focusColorIndex => (levelNumber - 1) % colorCount;

  /// Readable name for the priority color
  String get focusColorName {
    const names = [
      'Azure',
      'Emerald',
      'Amber',
      'Ruby',
      'Violet',
      'Cyan',
      'Rose',
      'Lime',
    ];
    return names[focusColorIndex % names.length];
  }

  /// Name of the special curiosity task
  String get specialTaskName => '$focusColorName Affinity';

  /// Clear description of the special curiosity task
  String get specialTaskDescription =>
      'Color Affinity: Restore all $focusColorName tiles first for +50 XP bonus!';

  /// Calculate difficulty rating (1-10)
  int get difficultyRating {
    int rating = 1;
    // Grid size factor
    rating += (gridSize - 5) ~/ 2;
    // Color variety factor
    rating += (colorCount - 3) ~/ 2;
    // Fill density factor
    rating += (fillPercentage * 10).round() - 4;
    return rating.clamp(1, 10);
  }

  /// Get level name
  String get displayName => 'Level $levelNumber';

  /// Get level description
  String get description => '${gridSize}x$gridSize grid • $colorCount colors';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PuzzleLevel &&
          runtimeType == other.runtimeType &&
          levelNumber == other.levelNumber;

  @override
  int get hashCode => levelNumber.hashCode;

  @override
  String toString() =>
      'PuzzleLevel($levelNumber: ${gridSize}x$gridSize, $colorCount colors)';

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'levelNumber': levelNumber,
    'gridSize': gridSize,
    'colorCount': colorCount,
    'fillPercentage': fillPercentage,
    'targetScore': targetScore,
    'allowDiagonalMoves': allowDiagonalMoves,
  };

  /// Create from JSON
  factory PuzzleLevel.fromJson(Map<String, dynamic> json) {
    return PuzzleLevel(
      levelNumber: json['levelNumber'] as int,
      gridSize: json['gridSize'] as int,
      colorCount: json['colorCount'] as int,
      fillPercentage: json['fillPercentage'] as double,
      targetScore: json['targetScore'] as int? ?? 100,
      allowDiagonalMoves: json['allowDiagonalMoves'] as bool? ?? false,
    );
  }
}

/// Factory for generating unlimited puzzle levels
class PuzzleLevelFactory {
  /// Generate a level by number (unlimited levels)
  static PuzzleLevel generateLevel(int levelNumber) {
    // Grid size progression: starts at 5x5, increases every 3 levels
    // Max grid size is 12x12 for playability
    final baseGridSize = 5;
    final gridSizeIncrement = (levelNumber - 1) ~/ 3;
    final gridSize = (baseGridSize + gridSizeIncrement).clamp(5, 12);

    // Keep every level within the four-color capacity shared by all skins.
    // Bigger grids and denser patterns continue to raise the challenge.
    final baseColors = 3;
    final colorIncrement = (levelNumber - 1) ~/ 5;
    final colorCount = (baseColors + colorIncrement)
        .clamp(3, min(4, gridSize))
        .toInt();

    // Fill percentage: varies between 0.5 and 0.7 based on level
    // Higher levels have slightly more blocks (harder to solve)
    final fillPercentage = 0.5 + (levelNumber % 3) * 0.1;

    final initialBlockCount = _calculateInitialBlockCount(
      gridSize,
      colorCount,
      fillPercentage,
    );

    return PuzzleLevel(
      levelNumber: levelNumber,
      gridSize: gridSize,
      colorCount: colorCount,
      fillPercentage: fillPercentage.clamp(0.5, 0.7),
      targetScore: initialBlockCount * 10 + 50,
      allowDiagonalMoves: false,
    );
  }

  /// Generate first N levels
  static List<PuzzleLevel> generateLevels(int count) {
    return List.generate(count, (index) => generateLevel(index + 1));
  }

  /// Get difficulty color based on level number
  static Color getDifficultyColor(int levelNumber) {
    final difficulty = generateLevel(levelNumber).difficultyRating;
    final colors = [
      Colors.green, // Easy (1-2)
      Colors.lightGreen, // (3-4)
      Colors.yellow, // Medium (5-6)
      Colors.orange, // (7-8)
      Colors.red, // Hard (9-10)
    ];
    return colors[(difficulty - 1) ~/ 2].withValues(alpha: 0.8);
  }

  /// Check if level is unlocked based on player progress
  static bool isLevelUnlocked(int levelNumber, int highestCompletedLevel) {
    // Can play current level and next 2 levels
    return levelNumber <= highestCompletedLevel + 1;
  }
}

@immutable
class PuzzlePatternCell {
  final int row;
  final int col;
  final int colorIndex;

  const PuzzlePatternCell({
    required this.row,
    required this.col,
    required this.colorIndex,
  });

  Map<String, dynamic> toJson() => {
    'row': row,
    'col': col,
    'colorIndex': colorIndex,
  };

  factory PuzzlePatternCell.fromJson(Map<String, dynamic> json) {
    return PuzzlePatternCell(
      row: json['row'] as int,
      col: json['col'] as int,
      colorIndex: json['colorIndex'] as int,
    );
  }
}

@immutable
class PuzzlePattern {
  final String name;
  final List<PuzzlePatternCell> cells;

  const PuzzlePattern({required this.name, required this.cells});

  int? colorAt(int row, int col) {
    for (final cell in cells) {
      if (cell.row == row && cell.col == col) return cell.colorIndex;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'cells': cells.map((cell) => cell.toJson()).toList(),
  };

  factory PuzzlePattern.fromJson(Map<String, dynamic> json) {
    return PuzzlePattern(
      name: json['name'] as String,
      cells: (json['cells'] as List<dynamic>)
          .map(
            (cell) => PuzzlePatternCell.fromJson(cell as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

/// Produces small, recognizable pixel-art silhouettes for the level map.
class PuzzlePatternFactory {
  static const _patternNames = [
    'Heart',
    'Star',
    'Rocket',
    'Flower',
    'Diamond',
  ];

  static String nameForLevel(int levelNumber) =>
      _patternNames[(levelNumber - 1) % _patternNames.length];

  static PuzzlePattern generate(PuzzleLevel level, List<int> targetColors) {
    final targetCount = level.initialBlockCount;
    if (targetColors.length != targetCount) {
      throw ArgumentError.value(
        targetColors.length,
        'targetColors.length',
        'Must match the level target cell count ($targetCount).',
      );
    }

    final name = nameForLevel(level.levelNumber);
    final halfSize = max(1.0, (level.gridSize - 1) / 2);
    final positions = <(int, int)>[
      for (int row = 0; row < level.gridRows; row++)
        for (int col = 0; col < level.gridColumns; col++) (row, col),
    ];

    positions.sort((a, b) {
      final scoreDifference =
          _shapeScore(name, b.$1, b.$2, level.gridSize, halfSize) -
          _shapeScore(name, a.$1, a.$2, level.gridSize, halfSize);
      if (scoreDifference.abs() > 0.000001) {
        return scoreDifference > 0 ? 1 : -1;
      }
      final rowDifference = a.$1.compareTo(b.$1);
      return rowDifference != 0 ? rowDifference : a.$2.compareTo(b.$2);
    });

    final selected = positions.take(targetCount).toList()
      ..sort((a, b) {
        final rowDifference = a.$1.compareTo(b.$1);
        return rowDifference != 0 ? rowDifference : a.$2.compareTo(b.$2);
      });

    return PuzzlePattern(
      name: name,
      cells: List.generate(
        selected.length,
        (index) => PuzzlePatternCell(
          row: selected[index].$1,
          col: selected[index].$2,
          colorIndex: targetColors[index],
        ),
      ),
    );
  }

  static double _shapeScore(
    String name,
    int row,
    int col,
    int gridSize,
    double halfSize,
  ) {
    final x = (col - (gridSize - 1) / 2) / halfSize;
    final y = (row - (gridSize - 1) / 2) / halfSize;
    final radius = sqrt(x * x + y * y);
    final angle = atan2(y, x);

    switch (name) {
      case 'Heart':
        final heartY = -y;
        final equation =
            pow(x * x + heartY * heartY - 1, 3) - x * x * pow(heartY, 3);
        return -equation.toDouble();
      case 'Star':
        return 0.66 + 0.28 * cos(5 * angle) - radius;
      case 'Rocket':
        final bodyWidth = y < -0.2
            ? 0.26 + (y + 1) * 0.12
            : y < 0.45
            ? 0.34
            : 0.58;
        final body = bodyWidth - x.abs();
        final nose = 0.43 - sqrt(x * x + pow(y + 0.78, 2));
        final fins = y > 0.25 && y < 0.92
            ? 0.56 - x.abs() - (y - 0.58).abs() * 0.35
            : -1.0;
        return max(body, max(nose, fins));
      case 'Flower':
        return 0.62 + 0.2 * cos(6 * angle) - radius;
      case 'Crown':
        final base = (y > 0.1 && y < 0.7) ? (0.68 - x.abs()) : -1.0;
        final peakLeft = 0.4 - sqrt(pow(x + 0.5, 2) + pow(y + 0.2, 2));
        final peakCenter = 0.45 - sqrt(x * x + pow(y + 0.45, 2));
        final peakRight = 0.4 - sqrt(pow(x - 0.5, 2) + pow(y + 0.2, 2));
        return max(base, max(peakCenter, max(peakLeft, peakRight)));
      case 'Shield':
        final width = y < 0 ? 0.72 : (0.72 - pow(y, 1.8) * 0.8).toDouble();
        final body = width - x.abs();
        final topCut = y > -0.75 ? 0.5 : -1.0;
        return min(body, topCut);
      case 'Key':
        final ring = 0.42 - (sqrt(x * x + pow(y + 0.55, 2)) - 0.3).abs();
        final stem = (y > -0.25 && y < 0.85) ? (0.16 - x.abs()) : -1.0;
        final teeth = (y > 0.4 && y < 0.78 && x > 0 && x < 0.5) ? 0.35 : -1.0;
        return max(ring, max(stem, teeth));
      case 'Butterfly':
        final wings = (0.78 * sin(2 * angle).abs() + 0.2) - radius;
        final body = (y.abs() < 0.65) ? (0.14 - x.abs()) : -1.0;
        return max(wings, body);
      case 'Anchor':
        final ring = 0.3 - (sqrt(x * x + pow(y + 0.7, 2)) - 0.18).abs();
        final stem = (y > -0.55 && y < 0.65) ? (0.16 - x.abs()) : -1.0;
        final crossbar = (y > -0.25 && y < -0.1 && x.abs() < 0.55) ? 0.4 : -1.0;
        final crescent = (y > 0.25 && radius > 0.42 && radius < 0.78) ? 0.45 : -1.0;
        return max(ring, max(stem, max(crossbar, crescent)));
      case 'Diamond':
      default:
        return 1.18 - (x.abs() + y.abs());
    }
  }
}

int _calculateInitialBlockCount(
  int gridSize,
  int colorCount,
  double fillPercentage,
) {
  final totalCells = gridSize * gridSize;
  var count = (totalCells * fillPercentage).round();
  final remainder = count % gridSize;
  if (remainder != 0) {
    count += remainder >= gridSize / 2 ? gridSize - remainder : -remainder;
  }
  if (count < gridSize) count = gridSize;

  final minForColors = gridSize * colorCount;
  if (count < minForColors) {
    count = minForColors <= totalCells
        ? minForColors
        : (totalCells ~/ gridSize) * gridSize;
  }
  return count;
}

/// Represents a block cell on the grid (for puzzle mode)
@immutable
class PuzzleBlock {
  final String id;
  final int colorIndex;
  final int row;
  final int col;
  final bool isLocked; // For special blocks that can't move

  const PuzzleBlock({
    required this.id,
    required this.colorIndex,
    required this.row,
    required this.col,
    this.isLocked = false,
  });

  /// Get position as tuple
  (int, int) get position => (row, col);

  /// Create a copy with new position
  PuzzleBlock withPosition(int newRow, int newCol) {
    return PuzzleBlock(
      id: id,
      colorIndex: colorIndex,
      row: newRow,
      col: newCol,
      isLocked: isLocked,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PuzzleBlock &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'PuzzleBlock($id: color=$colorIndex at $row,$col)';

  /// Convert to JSON
  Map<String, dynamic> toJson() => {
    'id': id,
    'colorIndex': colorIndex,
    'row': row,
    'col': col,
    'isLocked': isLocked,
  };

  /// Create from JSON
  factory PuzzleBlock.fromJson(Map<String, dynamic> json) {
    return PuzzleBlock(
      id: json['id'] as String,
      colorIndex: json['colorIndex'] as int,
      row: json['row'] as int,
      col: json['col'] as int,
      isLocked: json['isLocked'] as bool? ?? false,
    );
  }
}

/// Result of a completed puzzle level
@immutable
class PuzzleLevelResult {
  final int levelNumber;
  final int score;
  final int movesUsed;
  final int rowsCleared;
  final int colsCleared;
  final Duration timeTaken;
  final bool isCompleted;
  final bool moveTargetMet;
  final bool timeTargetMet;
  final bool specialTaskMet;

  const PuzzleLevelResult({
    required this.levelNumber,
    required this.score,
    required this.movesUsed,
    required this.rowsCleared,
    required this.colsCleared,
    required this.timeTaken,
    required this.isCompleted,
    this.moveTargetMet = false,
    this.timeTargetMet = false,
    this.specialTaskMet = false,
  });

  /// Calculate objective-based star rating (1-3)
  int get starRating {
    if (!isCompleted) return 0;
    int stars = 1; // 1 star for picture completion
    if (moveTargetMet) stars++; // 2nd star for Move Mastery
    if (timeTargetMet) stars++; // 3rd star for Speed Runner
    return stars.clamp(1, 3);
  }
}
