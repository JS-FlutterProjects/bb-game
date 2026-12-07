import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/services.dart';

/// State of active Rival Bot Battle
class BotBattleState {
  final BotRival rival;
  final BotBattleTarget target;
  final List<List<int?>> playerGrid;
  final List<List<int?>> botGrid;
  final List<BlockPiece?> playerPieces;
  final List<BlockPiece?> botPieces;
  final int playerScore;
  final int botScore;
  final int playerCombo;
  final int botCombo;
  final int playerLinesCleared;
  final int botLinesCleared;
  final int? timeRemainingSeconds;
  final bool isPlayerDeadlocked;
  final bool isBotDeadlocked;
  final bool isBattleOver;
  final bool didPlayerWin;
  final String? winReason;
  final int incomingHazardCountForPlayer;
  final int incomingHazardCountForBot;
  final String botStatusText;

  const BotBattleState({
    required this.rival,
    required this.target,
    required this.playerGrid,
    required this.botGrid,
    required this.playerPieces,
    required this.botPieces,
    this.playerScore = 0,
    this.botScore = 0,
    this.playerCombo = 0,
    this.botCombo = 0,
    this.playerLinesCleared = 0,
    this.botLinesCleared = 0,
    this.timeRemainingSeconds,
    this.isPlayerDeadlocked = false,
    this.isBotDeadlocked = false,
    this.isBattleOver = false,
    this.didPlayerWin = false,
    this.winReason,
    this.incomingHazardCountForPlayer = 0,
    this.incomingHazardCountForBot = 0,
    this.botStatusText = 'Ready',
  });

  BotBattleState copyWith({
    BotRival? rival,
    BotBattleTarget? target,
    List<List<int?>>? playerGrid,
    List<List<int?>>? botGrid,
    List<BlockPiece?>? playerPieces,
    List<BlockPiece?>? botPieces,
    int? playerScore,
    int? botScore,
    int? playerCombo,
    int? botCombo,
    int? playerLinesCleared,
    int? botLinesCleared,
    int? timeRemainingSeconds,
    bool? isPlayerDeadlocked,
    bool? isBotDeadlocked,
    bool? isBattleOver,
    bool? didPlayerWin,
    String? winReason,
    int? incomingHazardCountForPlayer,
    int? incomingHazardCountForBot,
    String? botStatusText,
  }) {
    return BotBattleState(
      rival: rival ?? this.rival,
      target: target ?? this.target,
      playerGrid: playerGrid ?? this.playerGrid,
      botGrid: botGrid ?? this.botGrid,
      playerPieces: playerPieces ?? this.playerPieces,
      botPieces: botPieces ?? this.botPieces,
      playerScore: playerScore ?? this.playerScore,
      botScore: botScore ?? this.botScore,
      playerCombo: playerCombo ?? this.playerCombo,
      botCombo: botCombo ?? this.botCombo,
      playerLinesCleared: playerLinesCleared ?? this.playerLinesCleared,
      botLinesCleared: botLinesCleared ?? this.botLinesCleared,
      timeRemainingSeconds: timeRemainingSeconds ?? this.timeRemainingSeconds,
      isPlayerDeadlocked: isPlayerDeadlocked ?? this.isPlayerDeadlocked,
      isBotDeadlocked: isBotDeadlocked ?? this.isBotDeadlocked,
      isBattleOver: isBattleOver ?? this.isBattleOver,
      didPlayerWin: didPlayerWin ?? this.didPlayerWin,
      winReason: winReason ?? this.winReason,
      incomingHazardCountForPlayer:
          incomingHazardCountForPlayer ?? this.incomingHazardCountForPlayer,
      incomingHazardCountForBot:
          incomingHazardCountForBot ?? this.incomingHazardCountForBot,
      botStatusText: botStatusText ?? this.botStatusText,
    );
  }
}

class BotBattleNotifier extends StateNotifier<BotBattleState?> {
  final Random _random = Random();
  Timer? _botPacingTimer;
  Timer? _matchTimer;
  static const int gridSize = 8;
  static const int hazardColorIndex = 99; // Grey molten hazard block

  BotBattleNotifier() : super(null);

  /// Start a new bot battle against a realistic rival with a dynamic match target
  void startBattle({int playerTrophies = 500, BotBattleTarget? customTarget}) {
    _botPacingTimer?.cancel();
    _matchTimer?.cancel();
    final rival = BotRival.generateRandom(playerTrophies: playerTrophies);
    final target = customTarget ?? BotBattleTarget.generateRandom();

    final playerGrid = List.generate(
      gridSize,
      (_) => List<int?>.filled(gridSize, null),
    );
    final botGrid = List.generate(
      gridSize,
      (_) => List<int?>.filled(gridSize, null),
    );

    final playerPieces = PieceShapes.generateDiverseSet(_random, 3, 6, maxSize: 4);
    final botPieces = PieceShapes.generateDiverseSet(_random, 3, 6, maxSize: 4);

    state = BotBattleState(
      rival: rival,
      target: target,
      playerGrid: playerGrid,
      botGrid: botGrid,
      playerPieces: playerPieces.map((p) => p).toList(),
      botPieces: botPieces.map((p) => p).toList(),
      timeRemainingSeconds: target.type == BattleTargetType.timedBlitz ? target.targetValue : null,
      botStatusText: 'Ready to race!',
    );

    if (target.type == BattleTargetType.timedBlitz) {
      _startMatchTimer();
    }

    _scheduleBotNextMove();
  }

  void _startMatchTimer() {
    _matchTimer?.cancel();
    _matchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state == null || state!.isBattleOver) {
        timer.cancel();
        return;
      }

      final rem = (state!.timeRemainingSeconds ?? 1) - 1;
      if (rem <= 0) {
        timer.cancel();
        _handleTimeExpired();
      } else {
        state = state!.copyWith(timeRemainingSeconds: rem);
      }
    });
  }

  void _handleTimeExpired() {
    if (state == null || state!.isBattleOver) return;
    _matchTimer?.cancel();
    _botPacingTimer?.cancel();

    final isWin = state!.playerScore >= state!.botScore;
    final reason = isWin
        ? 'Time Up! You won with ${state!.playerScore} vs ${state!.botScore} pts!'
        : 'Time Up! ${state!.rival.username} had ${state!.botScore} vs ${state!.playerScore} pts';

    state = state!.copyWith(
      isBattleOver: true,
      didPlayerWin: isWin,
      winReason: reason,
      timeRemainingSeconds: 0,
      botStatusText: isWin ? 'Defeated on time!' : 'Won on time!',
    );
  }

  bool _isTargetMet({
    required BotBattleTarget target,
    required int score,
    required int lines,
    required int combo,
  }) {
    switch (target.type) {
      case BattleTargetType.scoreRace:
        return score >= target.targetValue;
      case BattleTargetType.linesClear:
        return lines >= target.targetValue;
      case BattleTargetType.comboRush:
        return combo >= target.targetValue;
      case BattleTargetType.timedBlitz:
        return false; // Handled by timer
    }
  }

  /// Player places a block
  Future<void> placePlayerPiece(int pieceIndex, int row, int col) async {
    if (state == null || state!.isBattleOver) return;

    final piece = state!.playerPieces[pieceIndex];
    if (piece == null) return;
    if (!_isValidPlacement(state!.playerGrid, piece, row, col)) return;

    // Play place SFX
    await AudioService().playPlaceSound();

    final newGrid = _copyGrid(state!.playerGrid);
    for (final cell in piece.occupiedCells) {
      newGrid[row + cell.x][col + cell.y] = piece.colorIndex;
    }

    // Check lines
    final clearResult = _checkAndClearLines(newGrid);
    int newScore = state!.playerScore + (clearResult.clearedCount * 20);
    int newCombo = clearResult.clearedCount > 0 ? state!.playerCombo + 1 : 0;
    int newLines = state!.playerLinesCleared + clearResult.clearedCount;

    // Escalating sound
    if (clearResult.clearedCount > 0) {
      await AudioService().playClearRowSound(combo: newCombo);
    }

    // Interactive Hazard Engine: 2+ lines cleared sends hazard blocks to bot!
    int hazardForBot = 0;
    if (clearResult.clearedCount >= 2) {
      hazardForBot = clearResult.clearedCount - 1;
      _spawnHazardOnGrid(state!.botGrid, hazardForBot);
    }

    // Replenish piece
    final newPieces = List<BlockPiece?>.from(state!.playerPieces);
    newPieces[pieceIndex] = PieceShapes.generateDiverseSet(_random, 1, 6, maxSize: 4).first;

    final isPlayerStuck = !_hasAnyValidMoves(newGrid, newPieces);

    // Target Condition Check: Did player achieve the objective?
    final playerReachedTarget = _isTargetMet(
      target: state!.target,
      score: newScore,
      lines: newLines,
      combo: newCombo,
    );

    if (playerReachedTarget) {
      _botPacingTimer?.cancel();
      _matchTimer?.cancel();
      state = state!.copyWith(
        playerGrid: newGrid,
        playerPieces: newPieces,
        playerScore: newScore,
        playerCombo: newCombo,
        playerLinesCleared: newLines,
        isBattleOver: true,
        didPlayerWin: true,
        winReason: 'Target Reached: ${state!.target.description}!',
        botStatusText: 'Defeated!',
      );
      return;
    }

    // Deadlock Check: Did player run out of moves?
    if (isPlayerStuck) {
      _botPacingTimer?.cancel();
      _matchTimer?.cancel();
      state = state!.copyWith(
        playerGrid: newGrid,
        playerPieces: newPieces,
        playerScore: newScore,
        playerCombo: newCombo,
        playerLinesCleared: newLines,
        isPlayerDeadlocked: true,
        isBattleOver: true,
        didPlayerWin: false,
        winReason: 'Out of valid moves!',
        botStatusText: 'Victory!',
      );
      return;
    }

    state = state!.copyWith(
      playerGrid: newGrid,
      playerPieces: newPieces,
      playerScore: newScore,
      playerCombo: newCombo,
      playerLinesCleared: newLines,
      isPlayerDeadlocked: false,
      isBattleOver: false,
      didPlayerWin: false,
    );
  }

  /// Pacing timer for human-like AI bot turn
  void _scheduleBotNextMove() {
    if (state == null || state!.isBattleOver) return;

    final rival = state!.rival;
    final delayMs = _random.nextInt(rival.maxPacingMs - rival.minPacingMs + 1) +
        rival.minPacingMs;

    _botPacingTimer?.cancel();
    _botPacingTimer = Timer(Duration(milliseconds: delayMs), () {
      _executeBotTurn();
    });
  }

  void _executeBotTurn() {
    if (state == null || state!.isBattleOver) return;

    // Bot evaluates best move
    final validMoves = <(int pieceIdx, int r, int c, int scorePotential)>[];

    for (int p = 0; p < state!.botPieces.length; p++) {
      final piece = state!.botPieces[p];
      if (piece == null) continue;

      for (int r = 0; r <= gridSize - piece.height; r++) {
        for (int c = 0; c <= gridSize - piece.width; c++) {
          if (_isValidPlacement(state!.botGrid, piece, r, c)) {
            // Evaluate line clear potential
            final tempGrid = _copyGrid(state!.botGrid);
            for (final cell in piece.occupiedCells) {
              tempGrid[r + cell.x][c + cell.y] = piece.colorIndex;
            }
            final lines = _countCompletedLines(tempGrid);
            validMoves.add((p, r, c, lines));
          }
        }
      }
    }

    if (validMoves.isEmpty) {
      // Bot is deadlocked! Player wins!
      _botPacingTimer?.cancel();
      _matchTimer?.cancel();
      state = state!.copyWith(
        isBotDeadlocked: true,
        isBattleOver: true,
        didPlayerWin: true,
        winReason: '${state!.rival.username} ran out of moves!',
        botStatusText: 'Deadlocked!',
      );
      return;
    }

    // Sort moves by clearing potential
    validMoves.sort((a, b) => b.$4.compareTo(a.$4));

    // Realistic human-like blunder rate
    final chosenMove = (_random.nextDouble() < state!.rival.blunderRate && validMoves.length > 1)
        ? validMoves[_random.nextInt(validMoves.length)]
        : validMoves.first;

    final pieceIdx = chosenMove.$1;
    final targetR = chosenMove.$2;
    final targetC = chosenMove.$3;
    final piece = state!.botPieces[pieceIdx]!;

    final newBotGrid = _copyGrid(state!.botGrid);
    for (final cell in piece.occupiedCells) {
      newBotGrid[targetR + cell.x][targetC + cell.y] = piece.colorIndex;
    }

    final clearResult = _checkAndClearLines(newBotGrid);
    final newScore = state!.botScore + (clearResult.clearedCount * 20);
    final newCombo = clearResult.clearedCount > 0 ? state!.botCombo + 1 : 0;
    final newBotLines = state!.botLinesCleared + clearResult.clearedCount;

    // If bot clears 2+ lines, send hazard to player!
    if (clearResult.clearedCount >= 2) {
      final hazards = clearResult.clearedCount - 1;
      _spawnHazardOnGrid(state!.playerGrid, hazards);
    }

    final newBotPieces = List<BlockPiece?>.from(state!.botPieces);
    newBotPieces[pieceIdx] = PieceShapes.generateDiverseSet(_random, 1, 6, maxSize: 4).first;

    final botDeadlocked = !_hasAnyValidMoves(newBotGrid, newBotPieces);

    // Target Check: Did bot achieve the objective?
    final botReachedTarget = _isTargetMet(
      target: state!.target,
      score: newScore,
      lines: newBotLines,
      combo: newCombo,
    );

    if (botReachedTarget) {
      _botPacingTimer?.cancel();
      _matchTimer?.cancel();
      state = state!.copyWith(
        botGrid: newBotGrid,
        botPieces: newBotPieces,
        botScore: newScore,
        botCombo: newCombo,
        botLinesCleared: newBotLines,
        isBattleOver: true,
        didPlayerWin: false,
        winReason: '${state!.rival.username} reached target first!',
        botStatusText: 'Goal Achieved!',
      );
      return;
    }

    if (botDeadlocked) {
      _botPacingTimer?.cancel();
      _matchTimer?.cancel();
      state = state!.copyWith(
        botGrid: newBotGrid,
        botPieces: newBotPieces,
        botScore: newScore,
        botCombo: newCombo,
        botLinesCleared: newBotLines,
        isBotDeadlocked: true,
        isBattleOver: true,
        didPlayerWin: true,
        winReason: '${state!.rival.username} ran out of moves!',
        botStatusText: 'Deadlocked!',
      );
      return;
    }

    state = state!.copyWith(
      botGrid: newBotGrid,
      botPieces: newBotPieces,
      botScore: newScore,
      botCombo: newCombo,
      botLinesCleared: newBotLines,
      isBotDeadlocked: false,
      isBattleOver: false,
      didPlayerWin: false,
      botStatusText: clearResult.clearedCount > 0 ? 'Clear x${clearResult.clearedCount}!' : 'Placed',
    );

    if (!state!.isBattleOver) {
      _scheduleBotNextMove();
    }
  }

  void _spawnHazardOnGrid(List<List<int?>> grid, int count) {
    // Inject hazard blocks into bottom row
    for (int i = 0; i < count; i++) {
      for (int c = 0; c < gridSize; c++) {
        if (grid[gridSize - 1][c] == null) {
          grid[gridSize - 1][c] = hazardColorIndex;
          break;
        }
      }
    }
  }

  bool _isValidPlacement(List<List<int?>> grid, BlockPiece piece, int row, int col) {
    for (final cell in piece.occupiedCells) {
      final r = row + cell.x;
      final c = col + cell.y;
      if (r < 0 || r >= gridSize || c < 0 || c >= gridSize) return false;
      if (grid[r][c] != null) return false;
    }
    return true;
  }

  bool _hasAnyValidMoves(List<List<int?>> grid, List<BlockPiece?> pieces) {
    for (final piece in pieces) {
      if (piece == null) continue;
      for (int r = 0; r <= gridSize - piece.height; r++) {
        for (int c = 0; c <= gridSize - piece.width; c++) {
          if (_isValidPlacement(grid, piece, r, c)) return true;
        }
      }
    }
    return false;
  }

  int _countCompletedLines(List<List<int?>> grid) {
    int lines = 0;
    for (int r = 0; r < gridSize; r++) {
      if (grid[r].every((c) => c != null)) lines++;
    }
    for (int c = 0; c < gridSize; c++) {
      bool full = true;
      for (int r = 0; r < gridSize; r++) {
        if (grid[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) lines++;
    }
    return lines;
  }

  _ClearResult _checkAndClearLines(List<List<int?>> grid) {
    int cleared = 0;
    for (int r = 0; r < gridSize; r++) {
      if (grid[r].every((c) => c != null)) {
        cleared++;
        for (int c = 0; c < gridSize; c++) {
          grid[r][c] = null;
        }
      }
    }
    for (int c = 0; c < gridSize; c++) {
      bool full = true;
      for (int r = 0; r < gridSize; r++) {
        if (grid[r][c] == null) {
          full = false;
          break;
        }
      }
      if (full) {
        cleared++;
        for (int r = 0; r < gridSize; r++) {
          grid[r][c] = null;
        }
      }
    }
    return _ClearResult(grid: grid, clearedCount: cleared);
  }

  List<List<int?>> _copyGrid(List<List<int?>> source) {
    return source.map((r) => List<int?>.from(r)).toList();
  }

  @override
  void dispose() {
    _botPacingTimer?.cancel();
    _matchTimer?.cancel();
    super.dispose();
  }
}

class _ClearResult {
  final List<List<int?>> grid;
  final int clearedCount;
  _ClearResult({required this.grid, required this.clearedCount});
}

final botBattleProvider = StateNotifierProvider<BotBattleNotifier, BotBattleState?>((ref) {
  return BotBattleNotifier();
});
