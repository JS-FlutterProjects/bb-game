import 'game_mode.dart';
import 'block_piece.dart';

/// Game state specifically for two player mode
class TwoPlayerGameState {
  final GameMode mode;
  final List<List<int?>> grid;
  final List<BlockPiece?> availablePieces;
  
  // Player 1 data
  final int player1Score;
  final int player1LinesCleared;
  final int player1BlocksPlaced;
  final int player1Combos;
  
  // Player 2 data
  final int player2Score;
  final int player2LinesCleared;
  final int player2BlocksPlaced;
  final int player2Combos;
  
  // Turn management
  final int currentPlayer; // 1 or 2
  final int turnCount;
  final int maxTurns; // Optional turn limit
  
  // Game status
  final bool isGameOver;
  final int? winner; // null = ongoing, 0 = draw, 1 = player 1, 2 = player 2
  final String? endReason; // "score", "turns", "no_moves", "forfeit"
  
  // Timer for timed modes (optional)
  final int? player1TimeRemaining;
  final int? player2TimeRemaining;
  
  // UI state
  final List<GridPosition> lastClearedPositions;
  final Set<int> clearingRows;
  final Set<int> clearingCols;
  final BlockPiece? draggedPiece;
  final int? draggedPieceIndex;
  
  const TwoPlayerGameState({
    required this.mode,
    required this.grid,
    required this.availablePieces,
    this.player1Score = 0,
    this.player1LinesCleared = 0,
    this.player1BlocksPlaced = 0,
    this.player1Combos = 0,
    this.player2Score = 0,
    this.player2LinesCleared = 0,
    this.player2BlocksPlaced = 0,
    this.player2Combos = 0,
    this.currentPlayer = 1,
    this.turnCount = 0,
    this.maxTurns = 20, // Default 10 turns per player
    this.isGameOver = false,
    this.winner,
    this.endReason,
    this.player1TimeRemaining,
    this.player2TimeRemaining,
    this.lastClearedPositions = const [],
    this.clearingRows = const {},
    this.clearingCols = const {},
    this.draggedPiece,
    this.draggedPieceIndex,
  });

  TwoPlayerGameState copyWith({
    GameMode? mode,
    List<List<int?>>? grid,
    List<BlockPiece?>? availablePieces,
    int? player1Score,
    int? player1LinesCleared,
    int? player1BlocksPlaced,
    int? player1Combos,
    int? player2Score,
    int? player2LinesCleared,
    int? player2BlocksPlaced,
    int? player2Combos,
    int? currentPlayer,
    int? turnCount,
    int? maxTurns,
    bool? isGameOver,
    int? winner,
    String? endReason,
    int? player1TimeRemaining,
    int? player2TimeRemaining,
    List<GridPosition>? lastClearedPositions,
    Set<int>? clearingRows,
    Set<int>? clearingCols,
    bool clearDraggedPiece = false,
    bool clearDraggedPieceIndex = false,
    BlockPiece? draggedPiece,
    int? draggedPieceIndex,
  }) {
    return TwoPlayerGameState(
      mode: mode ?? this.mode,
      grid: grid ?? this.grid,
      availablePieces: availablePieces ?? this.availablePieces,
      player1Score: player1Score ?? this.player1Score,
      player1LinesCleared: player1LinesCleared ?? this.player1LinesCleared,
      player1BlocksPlaced: player1BlocksPlaced ?? this.player1BlocksPlaced,
      player1Combos: player1Combos ?? this.player1Combos,
      player2Score: player2Score ?? this.player2Score,
      player2LinesCleared: player2LinesCleared ?? this.player2LinesCleared,
      player2BlocksPlaced: player2BlocksPlaced ?? this.player2BlocksPlaced,
      player2Combos: player2Combos ?? this.player2Combos,
      currentPlayer: currentPlayer ?? this.currentPlayer,
      turnCount: turnCount ?? this.turnCount,
      maxTurns: maxTurns ?? this.maxTurns,
      isGameOver: isGameOver ?? this.isGameOver,
      winner: winner ?? this.winner,
      endReason: endReason ?? this.endReason,
      player1TimeRemaining: player1TimeRemaining ?? this.player1TimeRemaining,
      player2TimeRemaining: player2TimeRemaining ?? this.player2TimeRemaining,
      lastClearedPositions: lastClearedPositions ?? this.lastClearedPositions,
      clearingRows: clearingRows ?? this.clearingRows,
      clearingCols: clearingCols ?? this.clearingCols,
      draggedPiece: clearDraggedPiece ? null : (draggedPiece ?? this.draggedPiece),
      draggedPieceIndex: clearDraggedPieceIndex ? null : (draggedPieceIndex ?? this.draggedPieceIndex),
    );
  }

  /// Get current player's score
  int get currentPlayerScore => currentPlayer == 1 ? player1Score : player2Score;
  
  /// Get player 1's stats map
  Map<String, int> get player1Stats => {
    'score': player1Score,
    'lines': player1LinesCleared,
    'blocks': player1BlocksPlaced,
    'combos': player1Combos,
  };
  
  /// Get player 2's stats map
  Map<String, int> get player2Stats => {
    'score': player2Score,
    'lines': player2LinesCleared,
    'blocks': player2BlocksPlaced,
    'combos': player2Combos,
  };

  /// Get winner display text
  String get winnerText {
    if (!isGameOver) return 'Game in Progress';
    if (winner == 0) return 'It\'s a Draw!';
    if (winner == 1) return 'Player 1 Wins!';
    if (winner == 2) return 'Player 2 Wins!';
    return 'Game Over';
  }

  /// Get score difference
  int get scoreDifference => player1Score - player2Score;

  /// Check if it's player 1's turn
  bool get isPlayer1Turn => currentPlayer == 1;

  /// Check if it's player 2's turn
  bool get isPlayer2Turn => currentPlayer == 2;

  /// Get remaining turns
  int get remainingTurns => maxTurns - turnCount;

  /// Check if turns are exhausted
  bool get isTurnsExhausted => turnCount >= maxTurns;

  /// Convert to JSON for saving
  Map<String, dynamic> toJson() => {
    'modeId': mode.id,
    'grid': grid,
    'availablePieces': availablePieces.map((p) => p?.toJson()).toList(),
    'player1Score': player1Score,
    'player1LinesCleared': player1LinesCleared,
    'player1BlocksPlaced': player1BlocksPlaced,
    'player1Combos': player1Combos,
    'player2Score': player2Score,
    'player2LinesCleared': player2LinesCleared,
    'player2BlocksPlaced': player2BlocksPlaced,
    'player2Combos': player2Combos,
    'currentPlayer': currentPlayer,
    'turnCount': turnCount,
    'maxTurns': maxTurns,
    'isGameOver': isGameOver,
    'winner': winner,
    'endReason': endReason,
    'player1TimeRemaining': player1TimeRemaining,
    'player2TimeRemaining': player2TimeRemaining,
  };
}

/// Extension methods for GameMode to support 2P
extension TwoPlayerModeExtension on GameMode {
  /// Get max turns for 2P mode
  int get twoPlayerMaxTurns {
    switch (id) {
      case 'speed':
        return 10; // 5 turns each for speed
      case 'zen':
        return 20; // 10 turns each for zen
      default:
        return 20; // Default 10 turns each
    }
  }
}

/// Player stats for end-game display
class PlayerEndGameStats {
  final int playerNumber;
  final int score;
  final int linesCleared;
  final int blocksPlaced;
  final int maxCombo;
  final bool isWinner;
  final int rank; // For leaderboards

  const PlayerEndGameStats({
    required this.playerNumber,
    required this.score,
    required this.linesCleared,
    required this.blocksPlaced,
    required this.maxCombo,
    required this.isWinner,
    this.rank = 0,
  });
}
