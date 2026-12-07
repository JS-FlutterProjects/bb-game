import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../utils/thematic_grid_matrix.dart';

double _gridOccupancyRatio(List<List<int?>> grid, GameMode mode) {
  var filled = 0;
  var playable = 0;
  for (final row in grid) {
    for (final cell in row) {
      if (cell == ThematicGridMatrix.voidCell) continue;
      playable++;
      if (cell != null) filled++;
    }
  }
  if (playable <= 0) return 0.0;
  return filled / playable;
}

/// Which save slot and stats pipeline a play session belongs to.
/// Career (Continue / New Game) and Daily Challenge never share a snapshot.
enum GameSessionKind { career, dailyChallenge }

/// Represents the current state of an active game
class GameState {
  final GameMode mode;
  final List<List<int?>> grid; // null = empty, int = color index
  final List<BlockPiece?> availablePieces;
  final int score;
  final int combo;
  final int maxCombo;
  final int linesCleared;
  final int blocksPlaced;
  final bool isGameOver;
  final int? timeRemaining; // For timed modes
  final List<GridPosition> lastClearedPositions;
  final BlockPiece? draggedPiece;
  final int? draggedPieceIndex;
  final Set<int> clearingRows;
  final Set<int> clearingCols;
  final int undoCount;
  final int boostersUsed;
  final int currentPlayer; // For 2P mode: 1 or 2
  final GameSessionKind sessionKind;

  /// Daily-challenge progress excluding this session's contribution.
  final int challengeProgressAnchor;
  final int revivesUsed;

  const GameState({
    required this.mode,
    required this.grid,
    required this.availablePieces,
    this.score = 0,
    this.combo = 0,
    this.maxCombo = 0,
    this.linesCleared = 0,
    this.blocksPlaced = 0,
    this.isGameOver = false,
    this.timeRemaining,
    this.lastClearedPositions = const [],
    this.draggedPiece,
    this.draggedPieceIndex,
    this.clearingRows = const {},
    this.clearingCols = const {},
    this.undoCount = 0,
    this.boostersUsed = 0,
    this.currentPlayer = 1,
    this.sessionKind = GameSessionKind.career,
    this.challengeProgressAnchor = 0,
    this.revivesUsed = 0,
  });

  bool get isDailyChallenge => sessionKind == GameSessionKind.dailyChallenge;
  bool get isCareer => sessionKind == GameSessionKind.career;

  GameState copyWith({
    GameMode? mode,
    List<List<int?>>? grid,
    List<BlockPiece?>? availablePieces,
    int? score,
    int? combo,
    int? maxCombo,
    int? linesCleared,
    int? blocksPlaced,
    bool? isGameOver,
    int? timeRemaining,
    List<GridPosition>? lastClearedPositions,
    BlockPiece? draggedPiece,
    int? draggedPieceIndex,
    Set<int>? clearingRows,
    Set<int>? clearingCols,
    int? undoCount,
    int? boostersUsed,
    int? currentPlayer,
    GameSessionKind? sessionKind,
    int? challengeProgressAnchor,
    int? revivesUsed,
  }) {
    return GameState(
      mode: mode ?? this.mode,
      grid: grid ?? this.grid,
      availablePieces: availablePieces ?? this.availablePieces,
      score: score ?? this.score,
      combo: combo ?? this.combo,
      maxCombo: maxCombo ?? this.maxCombo,
      linesCleared: linesCleared ?? this.linesCleared,
      blocksPlaced: blocksPlaced ?? this.blocksPlaced,
      isGameOver: isGameOver ?? this.isGameOver,
      timeRemaining: timeRemaining ?? this.timeRemaining,
      lastClearedPositions: lastClearedPositions ?? this.lastClearedPositions,
      draggedPiece: draggedPiece ?? this.draggedPiece,
      draggedPieceIndex: draggedPieceIndex ?? this.draggedPieceIndex,
      clearingRows: clearingRows ?? this.clearingRows,
      clearingCols: clearingCols ?? this.clearingCols,
      undoCount: undoCount ?? this.undoCount,
      boostersUsed: boostersUsed ?? this.boostersUsed,
      currentPlayer: currentPlayer ?? this.currentPlayer,
      sessionKind: sessionKind ?? this.sessionKind,
      challengeProgressAnchor:
          challengeProgressAnchor ?? this.challengeProgressAnchor,
      revivesUsed: revivesUsed ?? this.revivesUsed,
    );
  }

  /// Check if undo is available
  bool get canUndo {
    if (!mode.allowUndo) return false;
    if (mode.maxUndoCount != null && undoCount >= mode.maxUndoCount!) {
      return false;
    }
    return blocksPlaced > 0;
  }

  /// Get empty piece slots count
  int get emptyPieceSlots => availablePieces.where((p) => p == null).length;

  /// Check if any valid moves exist
  bool hasValidMoves() {
    for (final piece in availablePieces) {
      if (piece == null) continue;
      if (_canPlacePieceAnywhere(piece)) return true;
    }
    return false;
  }

  bool _canPlacePieceAnywhere(BlockPiece piece) {
    for (int r = 0; r <= mode.gridRows - piece.height; r++) {
      for (int c = 0; c <= mode.gridColumns - piece.width; c++) {
        if (_isValidPlacementAt(piece, r, c)) return true;
      }
    }
    return false;
  }

  bool _isValidPlacementAt(BlockPiece piece, int row, int col) {
    for (final cell in piece.occupiedCells) {
      final gridR = row + cell.x;
      final gridC = col + cell.y;
      if (gridR < 0 ||
          gridR >= mode.gridRows ||
          gridC < 0 ||
          gridC >= mode.gridColumns) {
        return false;
      }
      if (grid[gridR][gridC] != null) return false;
    }
    return true;
  }
}

/// Game state notifier
class GameNotifier extends StateNotifier<GameState?> {
  final Random _random = Random();
  final AudioService _audio = AudioService();

  /// Ensures challenge/leaderboard stats are recorded once per session.
  bool _sessionStatsRecorded = false;

  GameNotifier() : super(null);

  List<BlockPiece> _generatePieces(
    List<List<int?>> grid,
    GameMode mode,
    int count,
    double fill,
  ) {
    List<BlockPiece> deal() => PieceShapes.generateDiverseSet(
      _random,
      count,
      8,
      maxSize: 6,
      gridFillRatio: fill,
    );

    if (mode.id != GameModes.thematic.id) return deal();

    for (var attempt = 0; attempt < 32; attempt++) {
      final pieces = deal();
      if (_hasPlayableMove(grid, pieces, mode)) return pieces;
    }

    final pieces = deal();
    pieces[0] = BlockPiece(
      shape: PieceShapes.monominoes.first,
      colorIndex: _random.nextInt(8),
      id: 'thematic_monomino_${DateTime.now().microsecondsSinceEpoch}',
    );
    return pieces;
  }

  bool _hasPlayableMove(
    List<List<int?>> grid,
    List<BlockPiece> pieces,
    GameMode mode,
  ) {
    for (final piece in pieces) {
      for (var row = 0; row <= mode.gridRows - piece.height; row++) {
        for (var col = 0; col <= mode.gridColumns - piece.width; col++) {
          var valid = true;
          for (final cell in piece.occupiedCells) {
            if (grid[row + cell.x][col + cell.y] != null) {
              valid = false;
              break;
            }
          }
          if (valid) return true;
        }
      }
    }
    return false;
  }

  /// Start a new game with the given mode.
  /// Does not touch the other session's continue-save on disk.
  /// Career callers that start a *fresh* run should [clearSavedGame] first.
  void startGame(
    GameMode mode, {
    GameSessionKind sessionKind = GameSessionKind.career,
    int challengeProgressAnchor = 0,
    int playerLevel = 0,
  }) {
    _sessionStatsRecorded = false;
    final grid = mode.id == GameModes.thematic.id
        ? ThematicGridMatrix.forLevel(playerLevel).createGrid()
        : List.generate(
            mode.gridRows,
            (_) => List.generate(mode.gridColumns, (_) => null),
          );

    final pieces = _generatePieces(
      grid,
      mode,
      3,
      _gridOccupancyRatio(grid, mode),
    );

    state = GameState(
      mode: mode,
      grid: grid,
      availablePieces: pieces,
      timeRemaining: mode.timeLimit,
      currentPlayer: 1,
      sessionKind: sessionKind,
      challengeProgressAnchor: challengeProgressAnchor,
    );
  }

  /// Start a tutorial game with pre-configured grid and pieces
  void startTutorialGame(List<List<int?>> grid, List<BlockPiece> pieces) {
    _sessionStatsRecorded = false;
    state = GameState(
      mode: GameModes.tutorial,
      grid: grid,
      availablePieces: pieces.map((p) => p).toList(),
      timeRemaining: null,
      currentPlayer: 1,
      sessionKind: GameSessionKind.career,
    );
  }

  /// Set specific pieces for tutorial (used between steps)
  void setTutorialPieces(List<BlockPiece> pieces) {
    if (state == null) return;

    state = state!.copyWith(availablePieces: pieces.map((p) => p).toList());
  }

  /// Place a piece on the grid
  Future<void> placePiece(int pieceIndex, int row, int col) async {
    if (state == null) return;

    final piece = state!.availablePieces[pieceIndex];
    if (piece == null) return;

    // Validate placement
    if (!_isValidPlacement(piece, row, col)) return;

    // Play place sound
    await _audio.playPlaceSound();

    // Place piece on grid
    final newGrid = _copyGrid();
    for (final cell in piece.occupiedCells) {
      final gridR = row + cell.x;
      final gridC = col + cell.y;
      newGrid[gridR][gridC] = piece.colorIndex;
    }

    // Award piece placement points (1 pt per block in the placed piece)
    var newScore = state!.score + piece.blockCount;
    var newBlocksPlaced = state!.blocksPlaced + piece.blockCount;

    // Remove piece from available
    final newPieces = List<BlockPiece?>.from(state!.availablePieces);
    newPieces[pieceIndex] = null;

    // Check for completed lines/columns/squares (with gravity cascade resolution if hasGravity)
    final clearResult = state!.mode.hasGravity
        ? _resolveGravityAndClears(newGrid, newScore, state!.combo)
        : _checkAndClearLines(newGrid, newScore, state!.combo);

    // If cleared something, play sound and update score with combo
    if (clearResult.clearedCount > 0) {
      await _audio.playClearRowSound();
      newScore = clearResult.newScore;
    }

    // Replenish the placed piece immediately
    final fill = _gridOccupancyRatio(clearResult.grid, state!.mode);
    final newPieceSet = _generatePieces(clearResult.grid, state!.mode, 1, fill);
    newPieces[pieceIndex] = newPieceSet.first;

    // Check for game over on the settled grid
    final hasMoves = _hasAnyValidMoves(clearResult.grid, newPieces);

    // For 2P mode, switch player
    final nextPlayer = state!.currentPlayer == 1 ? 2 : 1;

    final newCombo = clearResult.clearedCount > 0 ? state!.combo + 1 : 0;

    state = state!.copyWith(
      grid: clearResult.grid,
      availablePieces: newPieces,
      score: newScore,
      combo: newCombo,
      maxCombo: newCombo > state!.maxCombo ? newCombo : state!.maxCombo,
      linesCleared: state!.linesCleared + clearResult.clearedCount,
      blocksPlaced: newBlocksPlaced,
      isGameOver: !hasMoves,
      lastClearedPositions: clearResult.clearedPositions,
      clearingRows: clearResult.clearedRows,
      clearingCols: clearResult.clearedCols,
      currentPlayer: state!.mode.hasGravity ? state!.currentPlayer : nextPlayer,
    );
  }

  /// Use hammer power-up on a single block
  Future<void> useHammer(int row, int col) async {
    if (state == null) return;
    if (state!.grid[row][col] == null) return;

    await _audio.playBoosterSound();

    final newGrid = _copyGrid();
    final shatteredObstacle =
        newGrid[row][col] == ThematicGridMatrix.obstacleCell;
    newGrid[row][col] = null;

    if (state!.mode.hasGravity) {
      final res = _resolveGravityAndClears(newGrid, state!.score);
      final hasMoves = _hasAnyValidMoves(res.grid, state!.availablePieces);
      state = state!.copyWith(
        grid: res.grid,
        score: res.newScore,
        linesCleared: state!.linesCleared + res.clearedCount,
        lastClearedPositions: res.clearedPositions,
        isGameOver: !hasMoves,
        boostersUsed: state!.boostersUsed + 1,
      );
      return;
    }

    state = state!.copyWith(
      grid: newGrid,
      score: state!.score + (shatteredObstacle ? 10 : 0),
      isGameOver:
          state!.isGameOver &&
          !_hasAnyValidMoves(newGrid, state!.availablePieces),
      boostersUsed: state!.boostersUsed + 1,
    );
  }

  /// Use clear row power-up
  Future<void> useClearRow(int row) async {
    if (state == null) return;

    await _audio.playBoosterSound();
    await _audio.playClearRowSound();

    final newGrid = _copyGrid();
    final clearedPositions = <GridPosition>[];
    var shatteredObstacles = 0;

    for (int c = 0; c < state!.mode.gridColumns; c++) {
      if (newGrid[row][c] != null &&
          newGrid[row][c] != ThematicGridMatrix.voidCell) {
        if (newGrid[row][c] == ThematicGridMatrix.obstacleCell) {
          shatteredObstacles++;
        }
        clearedPositions.add(GridPosition(row, c));
        newGrid[row][c] = null;
      }
    }

    if (state!.mode.hasGravity) {
      final res = _resolveGravityAndClears(newGrid, state!.score + 10);
      final hasMoves = _hasAnyValidMoves(res.grid, state!.availablePieces);
      state = state!.copyWith(
        grid: res.grid,
        score: res.newScore,
        linesCleared: state!.linesCleared + 1 + res.clearedCount,
        lastClearedPositions: [...clearedPositions, ...res.clearedPositions],
        isGameOver: !hasMoves,
        boostersUsed: state!.boostersUsed + 1,
      );
      return;
    }

    state = state!.copyWith(
      grid: newGrid,
      score: state!.score + 10 + shatteredObstacles * 10,
      linesCleared: state!.linesCleared + 1,
      lastClearedPositions: clearedPositions,
      isGameOver:
          state!.isGameOver &&
          !_hasAnyValidMoves(newGrid, state!.availablePieces),
      boostersUsed: state!.boostersUsed + 1,
    );
  }

  /// Use clear column power-up
  Future<void> useClearColumn(int col) async {
    if (state == null) return;

    await _audio.playBoosterSound();
    await _audio.playClearRowSound();

    final newGrid = _copyGrid();
    final clearedPositions = <GridPosition>[];
    var shatteredObstacles = 0;

    for (int r = 0; r < state!.mode.gridRows; r++) {
      if (newGrid[r][col] != null &&
          newGrid[r][col] != ThematicGridMatrix.voidCell) {
        if (newGrid[r][col] == ThematicGridMatrix.obstacleCell) {
          shatteredObstacles++;
        }
        clearedPositions.add(GridPosition(r, col));
        newGrid[r][col] = null;
      }
    }

    if (state!.mode.hasGravity) {
      final res = _resolveGravityAndClears(newGrid, state!.score + 10);
      final hasMoves = _hasAnyValidMoves(res.grid, state!.availablePieces);
      state = state!.copyWith(
        grid: res.grid,
        score: res.newScore,
        linesCleared: state!.linesCleared + 1 + res.clearedCount,
        lastClearedPositions: [...clearedPositions, ...res.clearedPositions],
        isGameOver: !hasMoves,
        boostersUsed: state!.boostersUsed + 1,
      );
      return;
    }

    state = state!.copyWith(
      grid: newGrid,
      score: state!.score + 10 + shatteredObstacles * 10,
      linesCleared: state!.linesCleared + 1,
      lastClearedPositions: clearedPositions,
      isGameOver:
          state!.isGameOver &&
          !_hasAnyValidMoves(newGrid, state!.availablePieces),
      boostersUsed: state!.boostersUsed + 1,
    );
  }

  /// Shuffle available pieces
  Future<void> useShuffle() async {
    if (state == null) return;

    await _audio.playBoosterSound();

    final fill = _gridOccupancyRatio(state!.grid, state!.mode);
    final newPieces = _generatePieces(state!.grid, state!.mode, 3, fill);

    state = state!.copyWith(
      availablePieces: List<BlockPiece?>.from(newPieces),
      isGameOver:
          state!.isGameOver && !_hasAnyValidMoves(state!.grid, newPieces),
      boostersUsed: state!.boostersUsed + 1,
    );
  }

  /// Use 3x3 Bomb Blast power-up
  Future<void> useBomb3x3(int centerRow, int centerCol) async {
    if (state == null) return;

    await _audio.playBoosterSound();
    await _audio.playClearRowSound();
    EffectsService().heavyImpact();

    final newGrid = _copyGrid();
    final clearedPositions = <GridPosition>[];

    for (int r = centerRow - 1; r <= centerRow + 1; r++) {
      for (int c = centerCol - 1; c <= centerCol + 1; c++) {
        if (r >= 0 &&
            r < state!.mode.gridRows &&
            c >= 0 &&
            c < state!.mode.gridColumns) {
          if (newGrid[r][c] != null &&
              newGrid[r][c] != ThematicGridMatrix.voidCell) {
            clearedPositions.add(GridPosition(r, c));
            newGrid[r][c] = null;
          }
        }
      }
    }

    if (state!.mode.hasGravity) {
      final res = _resolveGravityAndClears(
        newGrid,
        state!.score + (clearedPositions.length * 10),
      );
      final hasMoves = _hasAnyValidMoves(res.grid, state!.availablePieces);
      state = state!.copyWith(
        grid: res.grid,
        score: res.newScore,
        linesCleared:
            state!.linesCleared +
            (clearedPositions.length >= 6 ? 2 : 1) +
            res.clearedCount,
        lastClearedPositions: [...clearedPositions, ...res.clearedPositions],
        isGameOver: !hasMoves,
        boostersUsed: state!.boostersUsed + 1,
      );
      return;
    }

    final hasMoves = _hasAnyValidMoves(newGrid, state!.availablePieces);

    state = state!.copyWith(
      grid: newGrid,
      score: state!.score + (clearedPositions.length * 10),
      linesCleared:
          state!.linesCleared + (clearedPositions.length >= 6 ? 2 : 1),
      lastClearedPositions: clearedPositions,
      isGameOver: !hasMoves,
      boostersUsed: state!.boostersUsed + 1,
    );
  }

  /// Use Lightning Cross Laser power-up (clears row and column)
  Future<void> useLightningLaser(int row, int col) async {
    if (state == null) return;

    await _audio.playBoosterSound();
    await _audio.playClearRowSound();
    EffectsService().heavyImpact();

    final newGrid = _copyGrid();
    final clearedPositions = <GridPosition>[];
    final clearedRows = <int>{row};
    final clearedCols = <int>{col};

    for (int c = 0; c < state!.mode.gridColumns; c++) {
      if (newGrid[row][c] != null &&
          newGrid[row][c] != ThematicGridMatrix.voidCell) {
        clearedPositions.add(GridPosition(row, c));
        newGrid[row][c] = null;
      }
    }
    for (int r = 0; r < state!.mode.gridRows; r++) {
      if (newGrid[r][col] != null &&
          newGrid[r][col] != ThematicGridMatrix.voidCell) {
        clearedPositions.add(GridPosition(r, col));
        newGrid[r][col] = null;
      }
    }

    if (state!.mode.hasGravity) {
      final res = _resolveGravityAndClears(
        newGrid,
        state!.score + (clearedPositions.length * 10),
      );
      final hasMoves = _hasAnyValidMoves(res.grid, state!.availablePieces);
      state = state!.copyWith(
        grid: res.grid,
        score: res.newScore,
        linesCleared: state!.linesCleared + 2 + res.clearedCount,
        lastClearedPositions: [...clearedPositions, ...res.clearedPositions],
        clearingRows: clearedRows,
        clearingCols: clearedCols,
        isGameOver: !hasMoves,
        boostersUsed: state!.boostersUsed + 1,
      );
      return;
    }

    final hasMoves = _hasAnyValidMoves(newGrid, state!.availablePieces);

    state = state!.copyWith(
      grid: newGrid,
      score: state!.score + (clearedPositions.length * 10),
      linesCleared: state!.linesCleared + 2,
      lastClearedPositions: clearedPositions,
      clearingRows: clearedRows,
      clearingCols: clearedCols,
      isGameOver: !hasMoves,
      boostersUsed: state!.boostersUsed + 1,
    );
  }

  /// Revive game after deadlock:
  /// Vaporizes center 4x4 blocks, refills tray with 3 guaranteed playable pieces,
  /// awards +100 bonus points, and resets game over status.
  /// Limited to 1 revive per run.
  Future<bool> reviveGame() async {
    if (state == null || state!.revivesUsed >= 1) return false;

    await _audio.playTriumphantFanfare();
    EffectsService().heavyImpact();

    final newGrid = _copyGrid();
    final clearedPositions = <GridPosition>[];

    final rows = state!.mode.gridRows;
    final cols = state!.mode.gridColumns;
    final startR = max(0, (rows - 4) ~/ 2);
    final endR = min(rows - 1, startR + 3);
    final startC = max(0, (cols - 4) ~/ 2);
    final endC = min(cols - 1, startC + 3);

    for (int r = startR; r <= endR; r++) {
      for (int c = startC; c <= endC; c++) {
        if (newGrid[r][c] != null) {
          clearedPositions.add(GridPosition(r, c));
          newGrid[r][c] = null;
        }
      }
    }

    final mode = state!.mode;
    List<BlockPiece> newPieces;
    if (mode.id == GameModes.thematic.id) {
      newPieces = _generatePieces(
        newGrid,
        mode,
        3,
        _gridOccupancyRatio(newGrid, mode),
      );
      if (!_hasPlayableMove(newGrid, newPieces, mode)) {
        for (var r = 0; r < rows; r++) {
          for (var c = 0; c < cols; c++) {
            if (newGrid[r][c] == ThematicGridMatrix.voidCell) continue;
            if (newGrid[r][c] != null) {
              clearedPositions.add(GridPosition(r, c));
              newGrid[r][c] = null;
            }
          }
        }
        newPieces = _generatePieces(
          newGrid,
          mode,
          3,
          _gridOccupancyRatio(newGrid, mode),
        );
      }
    } else {
      newPieces = [
        BlockPiece(
          shape: PieceShapes.monominoes.first,
          colorIndex: 0,
          id: 'revive_piece_1_${DateTime.now().millisecondsSinceEpoch}',
        ),
        BlockPiece(
          shape: PieceShapes.dominoes.first,
          colorIndex: 1,
          id: 'revive_piece_2_${DateTime.now().millisecondsSinceEpoch}',
        ),
        BlockPiece(
          shape: PieceShapes.tetrominoes[1],
          colorIndex: 2,
          id: 'revive_piece_3_${DateTime.now().millisecondsSinceEpoch}',
        ),
      ];
    }

    state = state!.copyWith(
      grid: newGrid,
      availablePieces: newPieces,
      score: state!.score + 100,
      isGameOver: false,
      revivesUsed: state!.revivesUsed + 1,
      lastClearedPositions: clearedPositions,
    );
    return true;
  }

  /// Reset the grid for a new level — clears all blocks, generates fresh pieces.
  /// Called when the player advances to the next level and continues playing.
  void resetGridForNewLevel({int playerLevel = 0}) {
    if (state == null) return;

    final mode = state!.mode;
    final grid = mode.id == GameModes.thematic.id
        ? ThematicGridMatrix.forLevel(playerLevel).createGrid()
        : List.generate(
            mode.gridRows,
            (_) => List.generate(mode.gridColumns, (_) => null),
          );

    final pieces = _generatePieces(grid, mode, 3, 0.0);

    state = GameState(
      mode: mode,
      grid: grid,
      availablePieces: pieces,
      timeRemaining: mode.timeLimit,
      currentPlayer: 1,
      sessionKind: state!.sessionKind,
      challengeProgressAnchor: state!.challengeProgressAnchor,
      // Keep accumulated stats across the same session
      score: state!.score,
      combo: 0,
      maxCombo: state!.maxCombo,
      linesCleared: state!.linesCleared,
      blocksPlaced: state!.blocksPlaced,
      boostersUsed: state!.boostersUsed,
      undoCount: state!.undoCount,
    );
  }

  /// Add bonus points directly to the current game score (e.g. from floating points surprise)
  void addBonusScore(int points) {
    if (state == null) return;
    state = state!.copyWith(score: state!.score + points);
  }

  /// Boost current combo count and adjust maxCombo accordingly (e.g. from floating combo surge)
  void boostCombo(int boost) {
    if (state == null) return;
    final newCombo = state!.combo + boost;
    state = state!.copyWith(
      combo: newCombo,
      maxCombo: newCombo > state!.maxCombo ? newCombo : state!.maxCombo,
    );
  }

  /// Start dragging a piece
  void startDrag(int pieceIndex) {
    if (state == null) return;
    state = state!.copyWith(
      draggedPiece: state!.availablePieces[pieceIndex],
      draggedPieceIndex: pieceIndex,
    );
  }

  /// End dragging
  void endDrag() {
    if (state == null) return;
    state = state!.copyWith(draggedPiece: null, draggedPieceIndex: null);
  }

  /// Rotate the currently dragged piece
  void rotateDraggedPiece() {
    if (state == null) return;
    if (state!.draggedPiece == null) return;
    if (!state!.mode.rotatePieces) return; // Only rotate if mode allows

    // Haptic feedback for rotation
    EffectsService().mediumImpact();

    final rotatedPiece = state!.draggedPiece!.rotated();

    state = state!.copyWith(draggedPiece: rotatedPiece);
  }

  /// Rotate a piece at specific index (for piece pool rotation)
  void rotatePiece(int pieceIndex) {
    if (state == null) return;
    if (!state!.mode.rotatePieces) return; // Only rotate if mode allows
    if (pieceIndex < 0 || pieceIndex >= state!.availablePieces.length) return;

    final piece = state!.availablePieces[pieceIndex];
    if (piece == null) return;

    // Haptic feedback for rotation
    EffectsService().mediumImpact();

    final rotatedPiece = piece.rotated();

    final newPieces = List<BlockPiece?>.from(state!.availablePieces);
    newPieces[pieceIndex] = rotatedPiece;

    state = state!.copyWith(availablePieces: newPieces);
  }

  /// End the game and update progress tracking (single-player only).
  /// Safe to call more than once per session — stats are recorded once.
  ///
  /// Career sessions update weekly quests only. Daily-challenge sessions update
  /// challenge progress only. Career profile stats / high score / leaderboard
  /// are recorded by [PlayerNotifier.recordGame] on career game-over.
  Future<GameSessionEndResult> endGame({
    bool completed = true,
    int gameDuration = 0,
    bool? usedUndo,
  }) async {
    if (state == null) return const GameSessionEndResult();

    final finalState = state!;
    ChallengeProgressResult? challengeResult;
    var weeklyCoins = 0;

    if (!_sessionStatsRecorded) {
      _sessionStatsRecorded = true;

      final challengeService = DailyChallengeService();
      await challengeService.initialize();

      if (finalState.isDailyChallenge) {
        challengeResult = await challengeService.applySessionProgress(
          score: finalState.score,
          linesCleared: finalState.linesCleared,
          blocksPlaced: finalState.blocksPlaced,
          comboCount: finalState.maxCombo,
          gameDuration: gameDuration,
          usedUndo: usedUndo ?? finalState.undoCount > 0,
          usedBooster: finalState.boostersUsed > 0,
          xpEarned: (finalState.score ~/ 10) + (finalState.linesCleared * 5),
          completed: completed,
          mode: finalState.mode,
          progressAnchor: finalState.challengeProgressAnchor,
          sessionFinished: true,
        );
      } else {
        weeklyCoins = await challengeService.updateWeeklyProgress(
          score: finalState.score,
          linesCleared: finalState.linesCleared,
          gameCompleted: completed,
        );
      }
    }

    if (finalState.isDailyChallenge) {
      await clearChallengeGame();
    } else {
      await clearSavedGame();
    }

    state = null;
    return GameSessionEndResult(
      challenge: challengeResult,
      weeklyCoins: weeklyCoins,
    );
  }

  /// Quick end without tracking (for app close/restart)
  void endGameQuick() {
    state = null;
  }

  /// Save current game state into the slot matching [GameState.sessionKind].
  Future<void> saveGame() async {
    final current = state;
    if (current == null) return;
    await _writeSession(
      current.isDailyChallenge
          ? StorageKeys.challengeGame
          : StorageKeys.currentGame,
      current,
    );
  }

  Future<void> saveCareerGame() async {
    final current = state;
    if (current == null || current.isDailyChallenge) return;
    await _writeSession(StorageKeys.currentGame, current);
  }

  Future<void> saveChallengeGame() async {
    final current = state;
    if (current == null || !current.isDailyChallenge) return;
    await _writeSession(StorageKeys.challengeGame, current);
  }

  Future<void> _writeSession(String key, GameState current) async {
    final storage = StorageService();
    await storage.initialize();

    final gameData = {
      'modeId': current.mode.id,
      'sessionKind': current.sessionKind.name,
      'challengeProgressAnchor': current.challengeProgressAnchor,
      'grid': current.grid
          .map((row) => row.map((cell) => cell).toList())
          .toList(),
      'availablePieces': current.availablePieces
          .map((p) => p?.toJson())
          .toList(),
      'score': current.score,
      'combo': current.combo,
      'maxCombo': current.maxCombo,
      'linesCleared': current.linesCleared,
      'blocksPlaced': current.blocksPlaced,
      'undoCount': current.undoCount,
      'boostersUsed': current.boostersUsed,
      'revivesUsed': current.revivesUsed,
      'currentPlayer': current.currentPlayer,
      'savedAt': DateTime.now().toIso8601String(),
    };

    await storage.saveJson(key, gameData);
  }

  /// Load the regular Continue Game session.
  Future<bool> loadSavedGame() async {
    return _loadSession(
      StorageKeys.currentGame,
      expectedKind: GameSessionKind.career,
      onCorrupt: clearSavedGame,
    );
  }

  /// Load the isolated daily-challenge session.
  Future<bool> loadChallengeGame() async {
    return _loadSession(
      StorageKeys.challengeGame,
      expectedKind: GameSessionKind.dailyChallenge,
      onCorrupt: clearChallengeGame,
    );
  }

  Future<bool> _loadSession(
    String key, {
    required GameSessionKind expectedKind,
    required Future<void> Function() onCorrupt,
  }) async {
    final storage = StorageService();
    await storage.initialize();

    final gameData = storage.loadJson(key);
    if (gameData == null) return false;

    try {
      final modeId = gameData['modeId'] as String?;
      if (modeId == null) {
        await onCorrupt();
        return false;
      }

      final mode = GameModes.byId(modeId);
      if (mode == null) {
        await onCorrupt();
        return false;
      }

      _sessionStatsRecorded = false;

      final gridData = gameData['grid'] as List<dynamic>?;
      final grid =
          gridData?.map((row) {
            return (row as List<dynamic>).map((cell) => cell as int?).toList();
          }).toList() ??
          List.generate(
            mode.gridRows,
            (_) => List.generate(mode.gridColumns, (_) => null),
          );

      final piecesData = gameData['availablePieces'] as List<dynamic>?;
      final pieces =
          piecesData?.map((p) {
            if (p == null) return null;
            return BlockPiece.fromJson(p as Map<String, dynamic>);
          }).toList() ??
          [null, null, null];

      final kindName = gameData['sessionKind'] as String?;
      final kind = GameSessionKind.values.asNameMap()[kindName] ?? expectedKind;

      state = GameState(
        mode: mode,
        grid: grid,
        availablePieces: pieces,
        score: gameData['score'] as int? ?? 0,
        combo: gameData['combo'] as int? ?? 0,
        maxCombo: gameData['maxCombo'] as int? ?? 0,
        linesCleared: gameData['linesCleared'] as int? ?? 0,
        blocksPlaced: gameData['blocksPlaced'] as int? ?? 0,
        undoCount: gameData['undoCount'] as int? ?? 0,
        boostersUsed: gameData['boostersUsed'] as int? ?? 0,
        revivesUsed: gameData['revivesUsed'] as int? ?? 0,
        currentPlayer: gameData['currentPlayer'] as int? ?? 1,
        sessionKind: kind,
        challengeProgressAnchor:
            gameData['challengeProgressAnchor'] as int? ?? 0,
      );

      return true;
    } catch (_) {
      await onCorrupt();
      return false;
    }
  }

  /// Whether a regular Continue Game snapshot exists.
  Future<bool> hasSavedGame() async {
    final storage = StorageService();
    await storage.initialize();
    return storage.hasKey(StorageKeys.currentGame);
  }

  Future<bool> hasChallengeGame() async {
    final storage = StorageService();
    await storage.initialize();
    return storage.hasKey(StorageKeys.challengeGame);
  }

  /// Clear the regular Continue Game snapshot only.
  Future<void> clearSavedGame() async {
    final storage = StorageService();
    await storage.initialize();
    await storage.remove(StorageKeys.currentGame);
  }

  Future<void> clearChallengeGame() async {
    final storage = StorageService();
    await storage.initialize();
    await storage.remove(StorageKeys.challengeGame);
  }

  /// Copy current grid
  List<List<int?>> _copyGrid() {
    return state!.grid.map((row) => List<int?>.from(row)).toList();
  }

  /// Check if placement is valid
  bool _isValidPlacement(BlockPiece piece, int row, int col) {
    for (final cell in piece.occupiedCells) {
      final gridR = row + cell.x;
      final gridC = col + cell.y;

      if (gridR < 0 ||
          gridR >= state!.mode.gridRows ||
          gridC < 0 ||
          gridC >= state!.mode.gridColumns) {
        return false;
      }
      if (state!.grid[gridR][gridC] != null) return false;
    }
    return true;
  }

  /// Check for valid moves
  bool _hasAnyValidMoves(List<List<int?>> grid, List<BlockPiece?> pieces) {
    for (final piece in pieces) {
      if (piece == null) continue;
      for (int r = 0; r <= state!.mode.gridRows - piece.height; r++) {
        for (int c = 0; c <= state!.mode.gridColumns - piece.width; c++) {
          if (_isValidPlacementForGrid(grid, piece, r, c)) return true;
        }
      }
    }
    return false;
  }

  bool _isValidPlacementForGrid(
    List<List<int?>> grid,
    BlockPiece piece,
    int row,
    int col,
  ) {
    for (final cell in piece.occupiedCells) {
      final gridR = row + cell.x;
      final gridC = col + cell.y;
      if (gridR < 0 ||
          gridR >= state!.mode.gridRows ||
          gridC < 0 ||
          gridC >= state!.mode.gridColumns) {
        return false;
      }
      if (grid[gridR][gridC] != null) return false;
    }
    return true;
  }

  /// Check and clear completed lines
  _ClearResult _checkAndClearLines(
    List<List<int?>> grid,
    int currentScore, [
    int currentCombo = 0,
  ]) {
    final mode = state!.mode;
    final isThematic = mode.id == GameModes.thematic.id;
    final clearedRows = <int>{};
    final clearedCols = <int>{};
    final clearedPositions = <GridPosition>[];
    final shatteredObstacles = <int>{};

    void clearCell(int row, int col) {
      final value = grid[row][col];
      if (isThematic && value == ThematicGridMatrix.voidCell) return;
      if (isThematic && value == ThematicGridMatrix.obstacleCell) {
        shatteredObstacles.add(row * mode.gridColumns + col);
      }
      if (!clearedPositions.any(
        (position) => position.row == row && position.col == col,
      )) {
        clearedPositions.add(GridPosition(row, col));
      }
      grid[row][col] = null;
    }

    bool rowIsFull(int row) => isThematic
        ? grid[row].every(
            (cell) => cell == ThematicGridMatrix.voidCell || cell != null,
          )
        : grid[row].every((cell) => cell != null);

    // Check rows
    if (mode.clearRows) {
      for (int r = 0; r < mode.gridRows; r++) {
        if (rowIsFull(r)) {
          clearedRows.add(r);
          for (int c = 0; c < mode.gridColumns; c++) {
            clearCell(r, c);
          }
        }
      }
    }

    // Check columns
    if (mode.clearColumns) {
      for (int c = 0; c < mode.gridColumns; c++) {
        bool full = true;
        for (int r = 0; r < mode.gridRows; r++) {
          if (isThematic && grid[r][c] == ThematicGridMatrix.voidCell) {
            continue;
          }
          if (grid[r][c] == null) {
            full = false;
            break;
          }
        }
        if (full) {
          clearedCols.add(c);
          for (int r = 0; r < mode.gridRows; r++) {
            clearCell(r, c);
          }
        }
      }
    }

    // Check 3x3 squares (Woodoku mode)
    int clearedSquareCount = 0;
    if (mode.clearSquares && mode.squareSize != null) {
      final sq = mode.squareSize!;
      for (int boxRow = 0; boxRow < mode.gridRows ~/ sq; boxRow++) {
        for (int boxCol = 0; boxCol < mode.gridColumns ~/ sq; boxCol++) {
          bool full = true;
          for (int r = boxRow * sq; r < boxRow * sq + sq; r++) {
            for (int c = boxCol * sq; c < boxCol * sq + sq; c++) {
              if (grid[r][c] == null) {
                full = false;
                break;
              }
            }
            if (!full) break;
          }
          if (full) {
            clearedSquareCount++;
            for (int r = boxRow * sq; r < boxRow * sq + sq; r++) {
              for (int c = boxCol * sq; c < boxCol * sq + sq; c++) {
                if (!clearedPositions.any((p) => p.row == r && p.col == c)) {
                  clearedPositions.add(GridPosition(r, c));
                }
                grid[r][c] = null;
              }
            }
          }
        }
      }
    }

    final clearedLines = clearedRows.length + clearedCols.length;
    final totalCleared = clearedLines + clearedSquareCount;
    var newScore = currentScore;

    if (totalCleared > 0) {
      // Exponential multi-line clear bonus
      int linePoints = 0;
      if (clearedLines == 1) {
        linePoints = 10;
      } else if (clearedLines == 2) {
        linePoints = 30; // Double Clear!
      } else if (clearedLines == 3) {
        linePoints = 60; // Triple Clear!
      } else if (clearedLines == 4) {
        linePoints = 100; // Quad Clear!
      } else if (clearedLines > 4) {
        linePoints = clearedLines * 10 + (clearedLines - 1) * 25;
      }

      // Woodoku 3x3 square clear bonus: 15 pts per square
      final squarePoints = clearedSquareCount * 15;

      // Combo streak bonus: consecutive clears chain combo multipliers
      final nextCombo = currentCombo + 1;
      int comboBonus = 0;
      if (nextCombo == 2) {
        comboBonus = 15;
      } else if (nextCombo == 3) {
        comboBonus = 30;
      } else if (nextCombo == 4) {
        comboBonus = 50;
      } else if (nextCombo >= 5) {
        comboBonus = 20 * nextCombo;
      }

      newScore += linePoints + squarePoints + comboBonus;
    }

    newScore += shatteredObstacles.length * 10;

    return _ClearResult(
      grid: grid,
      clearedRows: clearedRows,
      clearedCols: clearedCols,
      clearedPositions: clearedPositions,
      clearedCount: totalCleared,
      newScore: newScore,
    );
  }

  /// In Gravity Drop mode: pulls ungrounded blocks downward in each column.
  List<List<int?>> _applyGravity(List<List<int?>> grid) {
    final rows = state!.mode.gridRows;
    final cols = state!.mode.gridColumns;
    final newGrid = List.generate(rows, (r) => List<int?>.from(grid[r]));

    for (int c = 0; c < cols; c++) {
      int writeRow = rows - 1;
      for (int r = rows - 1; r >= 0; r--) {
        if (newGrid[r][c] != null) {
          final val = newGrid[r][c];
          if (writeRow != r) {
            newGrid[r][c] = null;
            newGrid[writeRow][c] = val;
          }
          writeRow--;
        }
      }
    }
    return newGrid;
  }

  /// Resolves vertical gravity and cascading chain reaction row clears in Gravity Drop mode.
  _ClearResult _resolveGravityAndClears(
    List<List<int?>> initialGrid,
    int currentScore, [
    int currentCombo = 0,
  ]) {
    // 1. Initial drop upon block placement
    var grid = _applyGravity(initialGrid);
    var totalClearedCount = 0;
    var totalScore = currentScore;
    final allClearedPositions = <GridPosition>[];
    final allClearedRows = <int>{};
    final allClearedCols = <int>{};

    int cascadeRounds = 0;
    const maxCascades = 12; // Safety guard against infinite loops

    while (cascadeRounds < maxCascades) {
      final res = _checkAndClearLines(
        grid,
        totalScore,
        currentCombo + cascadeRounds,
      );
      if (res.clearedCount == 0) {
        break; // Board reached stable equilibrium
      }

      totalClearedCount += res.clearedCount;
      // Cascade chain reaction bonus: +10 additional points per cascade wave
      final cascadeBonus = cascadeRounds > 0 ? (cascadeRounds * 10) : 0;
      totalScore = res.newScore + cascadeBonus;

      allClearedPositions.addAll(res.clearedPositions);
      allClearedRows.addAll(res.clearedRows);
      allClearedCols.addAll(res.clearedCols);

      // Settle blocks again into the cleared vacancies
      grid = _applyGravity(res.grid);
      cascadeRounds++;
    }

    return _ClearResult(
      grid: grid,
      clearedRows: allClearedRows,
      clearedCols: allClearedCols,
      clearedPositions: allClearedPositions,
      clearedCount: totalClearedCount,
      newScore: totalScore,
    );
  }

  /// Manually trigger game over (e.g. for timed modes when countdown finishes)
  void triggerGameOver() {
    if (state == null) return;
    state = state!.copyWith(isGameOver: true);
  }
}

class GameSessionEndResult {
  final ChallengeProgressResult? challenge;
  final int weeklyCoins;

  const GameSessionEndResult({this.challenge, this.weeklyCoins = 0});

  int get coinsAwarded => weeklyCoins + (challenge?.coinsAwarded ?? 0);
}

class _ClearResult {
  final List<List<int?>> grid;
  final Set<int> clearedRows;
  final Set<int> clearedCols;
  final List<GridPosition> clearedPositions;
  final int clearedCount;
  final int newScore;

  const _ClearResult({
    required this.grid,
    required this.clearedRows,
    required this.clearedCols,
    required this.clearedPositions,
    required this.clearedCount,
    required this.newScore,
  });
}

/// Provider for game state
final gameProvider = StateNotifierProvider<GameNotifier, GameState?>((ref) {
  return GameNotifier();
});

/// Provider for current score
final gameScoreProvider = Provider<int>((ref) {
  return ref.watch(gameProvider)?.score ?? 0;
});

/// Provider for game over status
final gameOverProvider = Provider<bool>((ref) {
  return ref.watch(gameProvider)?.isGameOver ?? false;
});

/// Provider for available pieces
final gamePiecesProvider = Provider<List<BlockPiece?>>((ref) {
  return ref.watch(gameProvider)?.availablePieces ?? [];
});
