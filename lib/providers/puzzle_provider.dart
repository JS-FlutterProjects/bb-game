import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Represents the current state of a puzzle level
class PuzzleLevelState {
  final PuzzleLevel level;
  final PuzzlePattern pattern;
  final List<PuzzleBlock> blocks;
  final int score;
  final int movesUsed;
  final bool isCompleted;
  final bool isGameOver;
  final DateTime startTime;

  /// When set, [timeElapsed] freezes at this instant (level complete / stop).
  final DateTime? endTime;
  final PuzzleBlock? draggedBlock;
  final bool specialTaskCompleted;

  const PuzzleLevelState({
    required this.level,
    required this.pattern,
    required this.blocks,
    this.score = 0,
    this.movesUsed = 0,
    this.isCompleted = false,
    this.isGameOver = false,
    required this.startTime,
    this.endTime,
    this.draggedBlock,
    this.specialTaskCompleted = false,
  });

  /// Get grid representation (null = empty, int = color index)
  List<List<int?>> get grid {
    final List<List<int?>> grid = List.generate(
      level.gridRows,
      (_) => List.generate(level.gridColumns, (_) => null as int?),
    );
    for (final block in blocks) {
      if (block.row >= 0 &&
          block.row < level.gridRows &&
          block.col >= 0 &&
          block.col < level.gridColumns) {
        grid[block.row][block.col] = block.colorIndex;
      }
    }
    return grid;
  }

  /// Get block at position
  PuzzleBlock? getBlockAt(int row, int col) {
    try {
      return blocks.firstWhere((b) => b.row == row && b.col == col);
    } catch (e) {
      return null;
    }
  }

  /// Check if position is empty
  bool isEmpty(int row, int col) => getBlockAt(row, col) == null;

  /// Check if position is valid
  bool isValidPosition(int row, int col) {
    return row >= 0 &&
        row < level.gridRows &&
        col >= 0 &&
        col < level.gridColumns;
  }

  /// Get time elapsed (frozen once [endTime] is set, e.g. on level complete)
  Duration get timeElapsed => (endTime ?? DateTime.now()).difference(startTime);

  bool get completedWithinTimeTarget =>
      isCompleted && timeElapsed.inSeconds <= level.timeTargetSeconds;

  int get matchedCellCount => pattern.cells.where((target) {
    return getBlockAt(target.row, target.col)?.colorIndex == target.colorIndex;
  }).length;

  int get focusColorTargetCount =>
      pattern.cells.where((c) => c.colorIndex == level.focusColorIndex).length;

  int get focusColorMatchedCount => pattern.cells.where((c) {
    return c.colorIndex == level.focusColorIndex &&
        getBlockAt(c.row, c.col)?.colorIndex == c.colorIndex;
  }).length;

  bool get isFocusColorFullyMatched =>
      focusColorTargetCount > 0 &&
      focusColorMatchedCount == focusColorTargetCount;

  bool get isMoveTargetMet => movesUsed <= level.maxMovesTarget;

  bool get isTimeTargetMet => timeElapsed.inSeconds <= level.timeTargetSeconds;

  int get calculatedStarRating {
    if (!isCompleted) return 0;
    int stars = 1;
    if (isMoveTargetMet) stars++;
    if (isTimeTargetMet) stars++;
    return stars.clamp(1, 3);
  }

  bool get isPatternSolved =>
      blocks.length == pattern.cells.length &&
      matchedCellCount == pattern.cells.length;

  PuzzleLevelState copyWith({
    PuzzleLevel? level,
    PuzzlePattern? pattern,
    List<PuzzleBlock>? blocks,
    int? score,
    int? movesUsed,
    bool? isCompleted,
    bool? isGameOver,
    DateTime? startTime,
    DateTime? endTime,
    bool clearDraggedBlock = false,
    PuzzleBlock? draggedBlock,
    bool? specialTaskCompleted,
  }) {
    return PuzzleLevelState(
      level: level ?? this.level,
      pattern: pattern ?? this.pattern,
      blocks: blocks ?? this.blocks,
      score: score ?? this.score,
      movesUsed: movesUsed ?? this.movesUsed,
      isCompleted: isCompleted ?? this.isCompleted,
      isGameOver: isGameOver ?? this.isGameOver,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      draggedBlock: clearDraggedBlock
          ? null
          : (draggedBlock ?? this.draggedBlock),
      specialTaskCompleted: specialTaskCompleted ?? this.specialTaskCompleted,
    );
  }

  /// Convert to JSON for saving
  Map<String, dynamic> toJson() => {
    'level': level.toJson(),
    'pattern': pattern.toJson(),
    'blocks': blocks.map((b) => b.toJson()).toList(),
    'score': score,
    'movesUsed': movesUsed,
    'isCompleted': isCompleted,
    'startTime': startTime.toIso8601String(),
    'specialTaskCompleted': specialTaskCompleted,
  };

  /// Create from JSON
  factory PuzzleLevelState.fromJson(Map<String, dynamic> json) {
    return PuzzleLevelState(
      level: PuzzleLevel.fromJson(json['level'] as Map<String, dynamic>),
      pattern: PuzzlePattern.fromJson(json['pattern'] as Map<String, dynamic>),
      blocks: (json['blocks'] as List<dynamic>)
          .map((b) => PuzzleBlock.fromJson(b as Map<String, dynamic>))
          .toList(),
      score: json['score'] as int,
      movesUsed: json['movesUsed'] as int,
      isCompleted: json['isCompleted'] as bool,
      startTime: DateTime.parse(json['startTime'] as String),
      specialTaskCompleted: json['specialTaskCompleted'] as bool? ?? false,
    );
  }
}

/// Puzzle level state notifier
class PuzzleLevelNotifier extends StateNotifier<PuzzleLevelState?> {
  final Random _random = Random();
  final AudioService _audio = AudioService();

  PuzzleLevelNotifier() : super(null);

  /// Start a new puzzle level
  Future<void> startLevel(PuzzleLevel level) async {
    final targetColors = _generateTargetColors(level);
    final pattern = PuzzlePatternFactory.generate(level, targetColors);
    final blocks = _generateScrambledBlocks(level, pattern);

    state = PuzzleLevelState(
      level: level,
      pattern: pattern,
      blocks: blocks,
      startTime: DateTime.now(),
    );
  }

  List<int> _generateTargetColors(PuzzleLevel level) {
    final lineCount = level.initialBlockCount ~/ level.gridSize;
    final lineColors = <int>[];
    if (lineCount >= level.colorCount) {
      lineColors.addAll(List.generate(level.colorCount, (index) => index));
      for (int index = level.colorCount; index < lineCount; index++) {
        lineColors.add(_random.nextInt(level.colorCount));
      }
    } else {
      lineColors.addAll(List.generate(lineCount, (index) => index));
    }

    final remaining = <int, int>{};
    for (final color in lineColors) {
      remaining[color] = (remaining[color] ?? 0) + level.gridSize;
    }

    final colors = <int>[];
    while (colors.length < level.initialBlockCount) {
      for (final color in lineColors.toSet()) {
        final count = remaining[color] ?? 0;
        if (count > 0) {
          colors.add(color);
          remaining[color] = count - 1;
        }
      }
    }
    return colors;
  }

  List<PuzzleBlock> _generateScrambledBlocks(
    PuzzleLevel level,
    PuzzlePattern pattern,
  ) {
    final positions = <(int, int)>[
      for (int row = 0; row < level.gridRows; row++)
        for (int col = 0; col < level.gridColumns; col++) (row, col),
    ]..shuffle(_random);
    final colors = pattern.cells.map((cell) => cell.colorIndex).toList()
      ..shuffle(_random);

    var blocks = List.generate(
      pattern.cells.length,
      (index) => PuzzleBlock(
        id: 'block_${level.levelNumber}_${index}_${_random.nextInt(1 << 32)}',
        colorIndex: colors[index],
        row: positions[index].$1,
        col: positions[index].$2,
      ),
    );

    if (_countMatchedCells(blocks, pattern) == pattern.cells.length &&
        blocks.length > 1) {
      blocks = [
        blocks.first.withPosition(
          positions[blocks.length].$1,
          positions[blocks.length].$2,
        ),
        ...blocks.skip(1),
      ];
    }
    return blocks;
  }

  int _countMatchedCells(List<PuzzleBlock> blocks, PuzzlePattern pattern) {
    final blockColors = <GridPosition, int>{
      for (final block in blocks)
        GridPosition(block.row, block.col): block.colorIndex,
    };
    return pattern.cells.where((target) {
      return blockColors[GridPosition(target.row, target.col)] ==
          target.colorIndex;
    }).length;
  }

  /// Move a block to a new position (swap if occupied)
  Future<void> moveBlock(String blockId, int newRow, int newCol) async {
    if (state == null) return;
    if (!state!.isValidPosition(newRow, newCol)) return;
    if (state!.isCompleted || state!.isGameOver) return;

    final block = state!.blocks.where((b) => b.id == blockId).firstOrNull;
    if (block == null) return;
    if (block.isLocked) return;

    // Check if target position has another block
    final targetBlock = state!.getBlockAt(newRow, newCol);
    if (targetBlock?.isLocked ?? false) return;

    List<PuzzleBlock> newBlocks;
    if (targetBlock != null && targetBlock.id != blockId) {
      // Swap positions
      newBlocks = state!.blocks.map((b) {
        if (b.id == blockId) {
          return b.withPosition(newRow, newCol);
        } else if (b.id == targetBlock.id) {
          return b.withPosition(block.row, block.col);
        }
        return b;
      }).toList();
    } else if (targetBlock == null) {
      // Move to empty space
      newBlocks = state!.blocks.map((b) {
        if (b.id == blockId) {
          return b.withPosition(newRow, newCol);
        }
        return b;
      }).toList();
    } else {
      return; // Same block, no move needed
    }

    // Play move sound
    await _audio.playPlaceSound();

    final matchedCells = _countMatchedCells(newBlocks, state!.pattern);
    final focusColorMatched = state!.pattern.cells.where((c) {
      if (c.colorIndex != state!.level.focusColorIndex) return false;
      return newBlocks.any(
        (b) =>
            b.row == c.row &&
            b.col == c.col &&
            b.colorIndex == c.colorIndex,
      );
    }).length;
    final focusColorTotal = state!.focusColorTargetCount;

    final newlyAchievedSpecialTask =
        !state!.specialTaskCompleted &&
        focusColorTotal > 0 &&
        focusColorMatched == focusColorTotal;

    final specialTaskBonus = newlyAchievedSpecialTask ? 50 : 0;

    state = state!.copyWith(
      blocks: newBlocks,
      score: matchedCells * 10 + (state!.specialTaskCompleted ? 50 : 0) + specialTaskBonus,
      movesUsed: state!.movesUsed + 1,
      draggedBlock: null,
      specialTaskCompleted: state!.specialTaskCompleted || newlyAchievedSpecialTask,
    );

    if (state!.isPatternSolved) {
      _completeLevel();
    }
  }

  /// Start dragging a block
  void startDrag(String blockId) {
    if (state == null) return;
    final block = state!.blocks.where((b) => b.id == blockId).firstOrNull;
    if (block != null && !block.isLocked) {
      state = state!.copyWith(draggedBlock: block);
    }
  }

  /// End dragging
  void endDrag() {
    if (state == null) return;
    state = state!.copyWith(clearDraggedBlock: true);
  }

  /// Complete the level
  void _completeLevel() {
    if (state == null || state!.isCompleted) return;

    final completedAt = DateTime.now();
    final timeTaken = completedAt.difference(state!.startTime);
    final timeTargetMet = timeTaken.inSeconds <= state!.level.timeTargetSeconds;
    final moveTargetMet = state!.movesUsed <= state!.level.maxMovesTarget;
    final specialTaskMet =
        state!.specialTaskCompleted || state!.isFocusColorFullyMatched;

    final completionBonus = 50;
    final timeBonus = timeTargetMet ? 25 : 0;
    final moveBonus = moveTargetMet ? 25 : 0;
    final specialBonus =
        (specialTaskMet && !state!.specialTaskCompleted) ? 50 : 0;

    state = state!.copyWith(
      score:
          state!.score +
          completionBonus +
          timeBonus +
          moveBonus +
          specialBonus,
      isCompleted: true,
      endTime: completedAt,
      specialTaskCompleted: specialTaskMet,
    );

    _audio.playBoosterSound();
  }

  /// Save current puzzle progress
  Future<void> saveProgress() async {
    if (state == null) return;

    final storage = StorageService();
    await storage.initialize();

    await storage.saveJson(StorageKeys.currentPuzzle, state!.toJson());
  }

  /// Load saved puzzle progress
  Future<bool> loadSavedPuzzle() async {
    final storage = StorageService();
    await storage.initialize();

    final data = storage.loadJson(StorageKeys.currentPuzzle);
    if (data == null) return false;

    try {
      state = PuzzleLevelState.fromJson(data);
      return true;
    } catch (e) {
      // Incompatible schema after an app update — drop only this continue save.
      await clearSavedPuzzle();
      return false;
    }
  }

  /// Clear saved puzzle
  Future<void> clearSavedPuzzle() async {
    final storage = StorageService();
    await storage.initialize();
    await storage.remove(StorageKeys.currentPuzzle);
  }

  /// Check if there's a saved puzzle
  Future<bool> hasSavedPuzzle() async {
    final storage = StorageService();
    await storage.initialize();
    return storage.hasKey(StorageKeys.currentPuzzle);
  }

  /// End the current puzzle
  void endPuzzle() {
    state = null;
  }

  /// Restart current level
  Future<void> restartLevel() async {
    if (state == null) return;
    await startLevel(state!.level);
  }

  /// Get hint - returns a suggested move
  (String blockId, int targetRow, int targetCol)? getHint() {
    if (state == null ||
        state!.isCompleted ||
        state!.isGameOver ||
        state!.isPatternSolved) {
      return null;
    }

    final currentMatches = state!.matchedCellCount;
    (String, int, int)? bestHint;
    var bestMatches = currentMatches;

    for (final block in state!.blocks) {
      if (block.isLocked) continue;
      final isInCorrectPosition = state!.pattern.cells.any(
        (target) =>
            target.row == block.row &&
            target.col == block.col &&
            target.colorIndex == block.colorIndex,
      );
      if (isInCorrectPosition) continue;

      for (final target in state!.pattern.cells) {
        if (target.colorIndex != block.colorIndex) continue;
        if (block.row == target.row && block.col == target.col) continue;

        final targetBlock = state!.getBlockAt(target.row, target.col);
        if (targetBlock?.isLocked ?? false) continue;
        final testBlocks = _simulateMove(block, target.row, target.col);
        final matches = _countMatchedCells(testBlocks, state!.pattern);
        if (matches > bestMatches) {
          bestHint = (block.id, target.row, target.col);
          bestMatches = matches;
        }
      }
    }

    return bestHint;
  }

  List<PuzzleBlock> _simulateMove(
    PuzzleBlock movingBlock,
    int targetRow,
    int targetCol,
  ) {
    final targetBlock = state!.getBlockAt(targetRow, targetCol);
    return state!.blocks.map((block) {
      if (block.id == movingBlock.id) {
        return block.withPosition(targetRow, targetCol);
      }
      if (block.id == targetBlock?.id) {
        return block.withPosition(movingBlock.row, movingBlock.col);
      }
      return block;
    }).toList();
  }
}

/// Provider for puzzle level state
final puzzleLevelProvider =
    StateNotifierProvider<PuzzleLevelNotifier, PuzzleLevelState?>((ref) {
      return PuzzleLevelNotifier();
    });

/// Provider for current puzzle score
final puzzleScoreProvider = Provider<int>((ref) {
  return ref.watch(puzzleLevelProvider)?.score ?? 0;
});

/// Provider for puzzle completion status
final puzzleCompletedProvider = Provider<bool>((ref) {
  return ref.watch(puzzleLevelProvider)?.isCompleted ?? false;
});

/// Provider for current puzzle level number
final puzzleLevelNumberProvider = Provider<int>((ref) {
  return ref.watch(puzzleLevelProvider)?.level.levelNumber ?? 1;
});

/// Provider for remaining blocks count
final puzzleRemainingBlocksProvider = Provider<int>((ref) {
  return ref.watch(puzzleLevelProvider)?.blocks.length ?? 0;
});

/// Provider for puzzle moves used
final puzzleMovesProvider = Provider<int>((ref) {
  return ref.watch(puzzleLevelProvider)?.movesUsed ?? 0;
});
