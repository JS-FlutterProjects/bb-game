import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';

double _twoPlayerGridFill(List<List<int?>> grid, GameMode mode) {
  var filled = 0;
  for (final r in grid) {
    for (final c in r) {
      if (c != null) filled++;
    }
  }
  final t = mode.gridRows * mode.gridColumns;
  if (t <= 0) return 0.0;
  return filled / t;
}

/// Two player game state notifier
class TwoPlayerNotifier extends StateNotifier<TwoPlayerGameState?> {
  final Random _random = Random();
  final AudioService _audio = AudioService();

  TwoPlayerNotifier() : super(null);

  /// Start a new two player game
  void startTwoPlayerGame(GameMode mode, {int? maxTurns}) {
    final grid = List.generate(
      mode.gridRows,
      (_) => List.generate(mode.gridColumns, (_) => null),
    );

    // Generate initial pieces
    final pieces = PieceShapes.generateDiverseSet(
      _random,
      3,
      8,
      maxSize: 5,
      gridFillRatio: _twoPlayerGridFill(grid, mode),
    );

    state = TwoPlayerGameState(
      mode: mode,
      grid: grid,
      availablePieces: pieces.map((p) => p).toList(),
      maxTurns: maxTurns ?? mode.twoPlayerMaxTurns,
      player1TimeRemaining: mode.timeLimit,
      player2TimeRemaining: mode.timeLimit,
      currentPlayer: 1,
      turnCount: 0,
    );
  }

  /// Place a piece on the grid for current player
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

    final isPlayer1 = state!.currentPlayer == 1;

    var newPlayer1Score = state!.player1Score;
    var newPlayer1Blocks = state!.player1BlocksPlaced;
    var newPlayer2Score = state!.player2Score;
    var newPlayer2Blocks = state!.player2BlocksPlaced;

    if (isPlayer1) {
      newPlayer1Blocks += piece.blockCount;
    } else {
      newPlayer2Blocks += piece.blockCount;
    }

    // Replace placed piece with a fresh piece so 3 pieces are ALWAYS available (no empty grey boxes)
    final newPieces = List<BlockPiece?>.from(state!.availablePieces);
    final fill = _twoPlayerGridFill(newGrid, state!.mode);
    final replacementSet = PieceShapes.generateDiverseSet(
      _random,
      1,
      8,
      maxSize: 5,
      gridFillRatio: fill,
    );
    newPieces[pieceIndex] = replacementSet.first;

    // Check for completed lines/columns/squares
    final clearResult = _checkAndClearLines(
      newGrid,
      isPlayer1 ? newPlayer1Score : newPlayer2Score,
    );

    // Track combos and award points (10 points per clear + combo bonus)
    var newPlayer1Combos = state!.player1Combos;
    var newPlayer2Combos = state!.player2Combos;

    if (clearResult.clearedCount > 0) {
      await _audio.playClearRowSound();
      if (isPlayer1) {
        newPlayer1Combos++;
        final comboBonus = (newPlayer1Combos - 1) * 5;
        newPlayer1Score += (clearResult.clearedCount * 10) + comboBonus;
      } else {
        newPlayer2Combos++;
        final comboBonus = (newPlayer2Combos - 1) * 5;
        newPlayer2Score += (clearResult.clearedCount * 10) + comboBonus;
      }
    } else {
      if (isPlayer1) {
        newPlayer1Combos = 0;
      } else {
        newPlayer2Combos = 0;
      }
    }

    // Update lines cleared
    var newPlayer1Lines = state!.player1LinesCleared;
    var newPlayer2Lines = state!.player2LinesCleared;

    if (isPlayer1) {
      newPlayer1Lines += clearResult.clearedCount;
    } else {
      newPlayer2Lines += clearResult.clearedCount;
    }

    // Check for game over conditions
    final hasMoves = _hasAnyValidMoves(clearResult.grid, newPieces);
    final isTurnsExhausted = state!.turnCount + 1 >= state!.maxTurns;

    // Switch player or end turn
    final nextPlayer = isPlayer1 ? 2 : 1;
    final newTurnCount = isPlayer1 ? state!.turnCount + 1 : state!.turnCount;

    // Check if game should end
    bool gameOver = false;
    int? winner;
    String? endReason;

    // First to 100 wins!
    if (newPlayer1Score >= 100) {
      gameOver = true;
      endReason = 'score';
      winner = 1;
    } else if (newPlayer2Score >= 100) {
      gameOver = true;
      endReason = 'score';
      winner = 2;
    } else if (!hasMoves) {
      gameOver = true;
      endReason = 'no_moves';
      winner = _determineWinner(newPlayer1Score, newPlayer2Score);
    } else if (isTurnsExhausted && !isPlayer1) {
      // Both players have played their turns
      gameOver = true;
      endReason = 'turns';
      winner = _determineWinner(newPlayer1Score, newPlayer2Score);
    }

    // Haptic feedback for turn switch
    if (!gameOver) {
      await EffectsService().mediumImpact();
    }

    state = state!.copyWith(
      grid: clearResult.grid,
      availablePieces: newPieces,
      player1Score: newPlayer1Score,
      player1LinesCleared: newPlayer1Lines,
      player1BlocksPlaced: newPlayer1Blocks,
      player1Combos: newPlayer1Combos,
      player2Score: newPlayer2Score,
      player2LinesCleared: newPlayer2Lines,
      player2BlocksPlaced: newPlayer2Blocks,
      player2Combos: newPlayer2Combos,
      currentPlayer: gameOver ? state!.currentPlayer : nextPlayer,
      turnCount: newTurnCount,
      isGameOver: gameOver,
      winner: winner,
      endReason: endReason,
      lastClearedPositions: clearResult.clearedPositions,
      clearingRows: clearResult.clearedRows,
      clearingCols: clearResult.clearedCols,
      clearDraggedPiece: true,
      clearDraggedPieceIndex: true,
    );

    // Save game if over
    if (gameOver) {
      await _saveGameResult();
    }
  }

  /// Determine winner based on scores
  int? _determineWinner(int p1Score, int p2Score) {
    if (p1Score > p2Score) return 1;
    if (p2Score > p1Score) return 2;
    return 0; // Draw
  }

  /// Forfeit current player
  Future<void> forfeit(int playerNumber) async {
    if (state == null || state!.isGameOver) return;

    final winner = playerNumber == 1 ? 2 : 1;

    await EffectsService().heavyImpact();

    state = state!.copyWith(
      isGameOver: true,
      winner: winner,
      endReason: 'forfeit',
    );

    await _saveGameResult();
  }

  /// Save game result to history
  Future<void> _saveGameResult() async {
    if (state == null) return;

    final storage = StorageService();
    await storage.initialize();

    // Save to two player game history
    final history = storage.loadTwoPlayerHistory();
    history.add({
      'timestamp': DateTime.now().toIso8601String(),
      'modeId': state!.mode.id,
      'player1Score': state!.player1Score,
      'player2Score': state!.player2Score,
      'winner': state!.winner,
      'turns': state!.turnCount,
    });

    // Keep only last 50 games
    if (history.length > 50) {
      history.removeAt(0);
    }

    await storage.saveTwoPlayerHistory(history);
  }

  /// End the game
  void endGame() {
    state = null;
  }

  /// Start drag operation
  void startDrag(int pieceIndex) {
    if (state == null) return;
    final piece = state!.availablePieces[pieceIndex];
    if (piece == null) return;

    EffectsService().lightImpact();

    state = state!.copyWith(draggedPiece: piece, draggedPieceIndex: pieceIndex);
  }

  /// End drag operation
  void endDrag() {
    if (state == null) return;
    state = state!.copyWith(
      clearDraggedPiece: true,
      clearDraggedPieceIndex: true,
    );
  }

  /// Rotate dragged piece
  void rotateDraggedPiece() {
    if (state == null) return;
    if (state!.draggedPiece == null) return;
    if (!state!.mode.rotatePieces) return;

    final pieceIndex = state!.draggedPieceIndex;
    if (pieceIndex == null) return;

    final rotatedPiece = state!.draggedPiece!.rotated();

    final newPieces = List<BlockPiece?>.from(state!.availablePieces);
    newPieces[pieceIndex] = rotatedPiece;

    EffectsService().mediumImpact();

    state = state!.copyWith(
      availablePieces: newPieces,
      draggedPiece: rotatedPiece,
    );
  }

  /// Update player timer
  void updateTimer(int player, int timeRemaining) {
    if (state == null || state!.isGameOver) return;

    if (player == 1) {
      state = state!.copyWith(player1TimeRemaining: timeRemaining);
    } else {
      state = state!.copyWith(player2TimeRemaining: timeRemaining);
    }

    // Check for timeout
    if (timeRemaining <= 0) {
      final winner = player == 1 ? 2 : 1;
      state = state!.copyWith(
        isGameOver: true,
        winner: winner,
        endReason: 'timeout',
      );
      _saveGameResult();
    }
  }

  /// Get end game statistics
  PlayerEndGameStats getEndGameStats(int playerNumber) {
    if (state == null) {
      return PlayerEndGameStats(
        playerNumber: playerNumber,
        score: 0,
        linesCleared: 0,
        blocksPlaced: 0,
        maxCombo: 0,
        isWinner: false,
      );
    }

    final isWinner = state!.winner == playerNumber;
    return PlayerEndGameStats(
      playerNumber: playerNumber,
      score: playerNumber == 1 ? state!.player1Score : state!.player2Score,
      linesCleared: playerNumber == 1
          ? state!.player1LinesCleared
          : state!.player2LinesCleared,
      blocksPlaced: playerNumber == 1
          ? state!.player1BlocksPlaced
          : state!.player2BlocksPlaced,
      maxCombo: playerNumber == 1 ? state!.player1Combos : state!.player2Combos,
      isWinner: isWinner,
    );
  }

  // Private helper methods

  List<List<int?>> _copyGrid() {
    return state!.grid.map((row) => List<int?>.from(row)).toList();
  }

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

      if (state!.grid[gridR][gridC] != null) {
        return false;
      }
    }
    return true;
  }

  bool _hasAnyValidMoves(List<List<int?>> grid, List<BlockPiece?> pieces) {
    for (final piece in pieces) {
      if (piece == null) continue;

      for (int r = 0; r < state!.mode.gridRows; r++) {
        for (int c = 0; c < state!.mode.gridColumns; c++) {
          if (_canPlacePieceAt(grid, piece, r, c)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  bool _canPlacePieceAt(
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

      if (grid[gridR][gridC] != null) {
        return false;
      }
    }
    return true;
  }

  _ClearResult _checkAndClearLines(List<List<int?>> grid, int currentScore) {
    final mode = state!.mode;
    final clearedRows = <int>{};
    final clearedCols = <int>{};
    final clearedPositions = <GridPosition>[];

    // Check rows
    if (mode.clearRows) {
      for (int r = 0; r < mode.gridRows; r++) {
        if (grid[r].every((cell) => cell != null)) {
          clearedRows.add(r);
          for (int c = 0; c < mode.gridColumns; c++) {
            clearedPositions.add(GridPosition(r, c));
            grid[r][c] = null;
          }
        }
      }
    }

    // Check columns
    if (mode.clearColumns) {
      for (int c = 0; c < mode.gridColumns; c++) {
        bool full = true;
        for (int r = 0; r < mode.gridRows; r++) {
          if (grid[r][c] == null) {
            full = false;
            break;
          }
        }
        if (full) {
          clearedCols.add(c);
          for (int r = 0; r < mode.gridRows; r++) {
            if (!clearedPositions.any((p) => p.row == r && p.col == c)) {
              clearedPositions.add(GridPosition(r, c));
            }
            grid[r][c] = null;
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

    // Award 10 points per cleared line or square
    final clearedCount =
        clearedRows.length + clearedCols.length + clearedSquareCount;

    return _ClearResult(
      grid: grid,
      clearedRows: clearedRows,
      clearedCols: clearedCols,
      clearedPositions: clearedPositions,
      clearedCount: clearedCount,
      newScore: currentScore + (clearedCount * 10),
      comboMultiplier: 1.0,
    );
  }
}

class _ClearResult {
  final List<List<int?>> grid;
  final Set<int> clearedRows;
  final Set<int> clearedCols;
  final List<GridPosition> clearedPositions;
  final int clearedCount;
  final int newScore;
  final double comboMultiplier;

  _ClearResult({
    required this.grid,
    required this.clearedRows,
    required this.clearedCols,
    required this.clearedPositions,
    required this.clearedCount,
    required this.newScore,
    required this.comboMultiplier,
  });
}

/// Provider for two player game state
final twoPlayerProvider =
    StateNotifierProvider<TwoPlayerNotifier, TwoPlayerGameState?>((ref) {
      return TwoPlayerNotifier();
    });

/// Provider for current player (1 or 2)
final currentPlayerProvider = Provider<int>((ref) {
  return ref.watch(twoPlayerProvider)?.currentPlayer ?? 1;
});

/// Provider for player 1 score
final player1ScoreProvider = Provider<int>((ref) {
  return ref.watch(twoPlayerProvider)?.player1Score ?? 0;
});

/// Provider for player 2 score
final player2ScoreProvider = Provider<int>((ref) {
  return ref.watch(twoPlayerProvider)?.player2Score ?? 0;
});

/// Provider for game over status
final twoPlayerGameOverProvider = Provider<bool>((ref) {
  return ref.watch(twoPlayerProvider)?.isGameOver ?? false;
});

/// Provider for winner
final twoPlayerWinnerProvider = Provider<int?>((ref) {
  return ref.watch(twoPlayerProvider)?.winner;
});

/// Provider for remaining turns
final remainingTurnsProvider = Provider<int>((ref) {
  final state = ref.watch(twoPlayerProvider);
  if (state == null) return 0;
  return state.maxTurns - state.turnCount;
});
