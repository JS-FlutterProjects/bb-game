import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../utils/app_theme.dart';
import '../utils/app_backgrounds.dart';
import '../utils/block_colors.dart';
import '../widgets/block_3d_cell.dart';
import '../widgets/instant_draggable.dart';
import '../widgets/gameplay_coach_mark.dart';
import '../widgets/screen_shake_wrapper.dart';
import '../widgets/tactile_particle_overlay.dart';
import '../widgets/floating_combo_badge.dart';

/// Two player game screen with turn-based gameplay
class TwoPlayerGameScreen extends ConsumerStatefulWidget {
  final GameMode mode;

  const TwoPlayerGameScreen({super.key, required this.mode});

  @override
  ConsumerState<TwoPlayerGameScreen> createState() =>
      _TwoPlayerGameScreenState();
}

class _TwoPlayerGameScreenState extends ConsumerState<TwoPlayerGameScreen> {
  Timer? _timer;
  int _gameDuration = 0;
  bool _showingGameOver = false;
  int _difficultyLevel = 1;
  int _maxTurns = 20;
  late GameMode _currentMode;

  int? _hoveredRow;
  int? _hoveredCol;
  BlockPiece? _hoveredPiece;
  bool _isValidHover = false;

  final GlobalKey _gridKey = GlobalKey();
  double _currentCellSize = 0.0;
  static const double kDragYOffset = -70.0;

  // ─── Animation Effects State ──────────────────────────────────────────────
  int _shakeTrigger = 0;
  final TactileParticleController _particleController =
      TactileParticleController();
  DopamineEvent? _activeDopamineEvent;

  @override
  void initState() {
    super.initState();
    AudioService().playBackgroundMusic();
    _currentMode = widget.mode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _startGame();
      unawaited(
        showGameplayCoachMark(
          context: context,
          modeId: 'two-player-${widget.mode.id}',
          modeName: 'Two Player ${widget.mode.name}',
          hasBoosters: false,
        ),
      );
    });
  }

  void _startGame() {
    // playBackgroundMusic() is idempotent — called in initState, no need to repeat
    final notifier = ref.read(twoPlayerProvider.notifier);
    notifier.startTwoPlayerGame(_currentMode, maxTurns: _maxTurns);

    // Start timer for timed modes
    if (_currentMode.timeLimit != null) {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      final state = ref.read(twoPlayerProvider);
      if (state == null || state.isGameOver) {
        timer.cancel();
        return;
      }

      setState(() => _gameDuration++);

      // Update player timer
      final notifier = ref.read(twoPlayerProvider.notifier);
      final currentPlayer = state.currentPlayer;
      final timeRemaining = currentPlayer == 1
          ? (state.player1TimeRemaining ?? widget.mode.timeLimit!)
          : (state.player2TimeRemaining ?? widget.mode.timeLimit!);

      if (timeRemaining > 0) {
        notifier.updateTimer(currentPlayer, timeRemaining - 1);
      }
    });
  }

  @override
  void dispose() {
    // BGM continues across screen transitions — don't stop it here
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(twoPlayerProvider);
    final settings = ref.watch(settingsProvider);
    final player = ref.watch(playerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundId = player.currentBackground;

    if (gameState == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Show game over dialog when game ends
    if (gameState.isGameOver && !_showingGameOver) {
      _showingGameOver = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showGameOverDialog(gameState);
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _confirmExit();
      },
      child: Container(
        decoration: AppBackgrounds.getDecoration(backgroundId, isDark),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
              onPressed: _confirmExit,
            ),
            title: Text(
              '${_currentMode.name} - 2P${_difficultyLevel > 1 ? ' (Lv $_difficultyLevel)' : ''}',
              style: TextStyle(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
                fontWeight: FontWeight.bold,
              ),
            ),
            actions: [
              // Turn indicator
              Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: gameState.currentPlayer == 1
                      ? Colors.blue.withValues(alpha: 0.2)
                      : Colors.red.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person,
                      size: 16,
                      color: gameState.currentPlayer == 1
                          ? Colors.blue
                          : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'P${gameState.currentPlayer}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: gameState.currentPlayer == 1
                            ? Colors.blue
                            : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              SafeArea(
                child: Column(
                  children: [
                    // Top video-style banner ad
                    const TopMediaBannerAd(),

                    // Player scores header
                    _buildPlayerScoresHeader(gameState, isDark),

                    // Game grid with screen shake
                    Expanded(
                      flex: 5,
                      child: Center(
                        child: ScreenShakeWrapper(
                          trigger: _shakeTrigger,
                          child: _buildGameGrid(gameState, settings, isDark),
                        ),
                      ),
                    ),

                    // Available pieces
                    Flexible(
                      flex: 2,
                      child: _buildPieceSelector(gameState, settings, isDark),
                    ),

                    // Remaining turns
                    if (gameState.maxTurns > 0)
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Text(
                          'Turn ${gameState.turnCount + 1} of ${gameState.maxTurns ~/ 2} rounds',
                          style: TextStyle(
                            fontSize: 14,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Tactile particle explosions
              TactileParticleOverlay(controller: _particleController),

              // Instant Dopamine Feedback Overlay
              if (_activeDopamineEvent != null)
                JuicyDopamineOverlay(
                  event: _activeDopamineEvent!,
                  onDismissed: () {
                    if (mounted) {
                      setState(() => _activeDopamineEvent = null);
                    }
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayerScoresHeader(TwoPlayerGameState state, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Player 1
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: state.currentPlayer == 1
                    ? Colors.blue.withValues(alpha: 0.2)
                    : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: state.currentPlayer == 1
                      ? Colors.blue
                      : Colors.transparent,
                  width: 2,
                ),
                boxShadow: state.currentPlayer == 1
                    ? [
                        BoxShadow(
                          color: Colors.blue.withValues(alpha: 0.35),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Player 1',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.blue,
                        ),
                      ),
                      if (state.player1Combos > 1) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'x${state.player1Combos}⚡',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${state.player1Score}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  if (widget.mode.timeLimit != null)
                    Text(
                      '${state.player1TimeRemaining ?? widget.mode.timeLimit}s',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            (state.player1TimeRemaining ??
                                    widget.mode.timeLimit!) <
                                10
                            ? Colors.red
                            : (isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(width: 16),

          // VS indicator
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Text(
              'VS',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),

          const SizedBox(width: 16),

          // Player 2
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: state.currentPlayer == 2
                    ? Colors.red.withValues(alpha: 0.2)
                    : (isDark ? AppColors.surfaceDark : AppColors.surfaceLight),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: state.currentPlayer == 2
                      ? Colors.red
                      : Colors.transparent,
                  width: 2,
                ),
                boxShadow: state.currentPlayer == 2
                    ? [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.35),
                          blurRadius: 10,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Player 2',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.red,
                        ),
                      ),
                      if (state.player2Combos > 1) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'x${state.player2Combos}⚡',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${state.player2Score}',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  if (widget.mode.timeLimit != null)
                    Text(
                      '${state.player2TimeRemaining ?? widget.mode.timeLimit}s',
                      style: TextStyle(
                        fontSize: 12,
                        color:
                            (state.player2TimeRemaining ??
                                    widget.mode.timeLimit!) <
                                10
                            ? Colors.red
                            : (isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameGrid(
    TwoPlayerGameState state,
    AppSettings settings,
    bool isDark,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth - 24;
        final maxHeight = constraints.maxHeight - 24;

        final cellWidth = maxWidth / state.mode.gridColumns;
        final cellHeight = maxHeight / state.mode.gridRows;
        final cellSize = min(cellWidth, cellHeight).clamp(24.0, 48.0);

        final gridWidth = state.mode.gridColumns * cellSize;
        final gridHeight = state.mode.gridRows * cellSize;

        _currentCellSize = cellSize;

        return Container(
          key: _gridKey,
          width: gridWidth + 4,
          height: gridHeight + 4,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [const Color(0xFF1E293B), const Color(0xFF0F172A)]
                  : [const Color(0xFFFFFFFF), const Color(0xFFF1F5F9)],
            ),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.15),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: GridView.builder(
            padding: const EdgeInsets.all(2),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: state.mode.gridColumns,
            ),
            itemCount: state.mode.gridColumns * state.mode.gridRows,
            itemBuilder: (context, index) {
              final row = index ~/ state.mode.gridColumns;
              final col = index % state.mode.gridColumns;
              final colorIndex = state.grid[row][col];

              final isClearing =
                  state.clearingRows.contains(row) ||
                  state.clearingCols.contains(col);

              return DragTarget<BlockPiece>(
                onWillAcceptWithDetails: (details) {
                  return false;
                },
                builder: (context, candidateData, rejectedData) {
                  bool isHighlighted = false;
                  bool isValid = false;
                  if (_hoveredPiece != null &&
                      _hoveredRow != null &&
                      _hoveredCol != null) {
                    for (final cell in _hoveredPiece!.occupiedCells) {
                      if (_hoveredRow! + cell.x == row &&
                          _hoveredCol! + cell.y == col) {
                        isHighlighted = true;
                        isValid = _isValidHover;
                        break;
                      }
                    }
                  }

                  if (isHighlighted &&
                      isValid &&
                      colorIndex == null &&
                      _hoveredPiece != null) {
                    return Stack(
                      children: [
                        Opacity(
                          opacity: 0.72,
                          child: Block3DCell(
                            colorIndex: _hoveredPiece!.colorIndex,
                            colorblind: settings.colorblindHighContrast,
                            skinId: ref.read(playerProvider).currentSkin,
                          ),
                        ),
                        Positioned.fill(
                          child: Container(
                            margin: const EdgeInsets.all(1.0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: Colors.cyanAccent.withValues(
                                  alpha: 0.85,
                                ),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.cyanAccent.withValues(
                                    alpha: 0.4,
                                  ),
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return Block3DCell(
                    colorIndex: colorIndex,
                    colorblind: settings.colorblindHighContrast,
                    isDark: isDark,
                    skinId: ref.read(playerProvider).currentSkin,
                    isHighlighted: isHighlighted && colorIndex == null,
                    highlightColor: isHighlighted
                        ? (isValid
                              ? Colors.green.withValues(alpha: 0.3)
                              : Colors.red.withValues(alpha: 0.3))
                        : isClearing
                        ? Colors.white.withValues(alpha: 0.3)
                        : null,
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPieceSelector(
    TwoPlayerGameState state,
    AppSettings settings,
    bool isDark,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableW = constraints.maxWidth;
        final availableH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 120.0;

        const vertPad = 16.0; // 8 top + 8 bottom
        final maxSlotH = (availableH - vertPad).clamp(0.0, 96.0);
        final maxSlotW = ((availableW - 48.0) / 3).clamp(0.0, 96.0);
        final slot = min(maxSlotW, maxSlotH);

        if (slot <= 0) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(3, (index) {
              final piece = state.availablePieces[index];

              if (piece == null) {
                return SizedBox(
                  width: slot,
                  height: slot,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.cardDark.withValues(alpha: 0.5)
                          : Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
              }

              return SizedBox(
                width: slot,
                height: slot,
                child: InstantDraggable<BlockPiece>(
                  data: piece,
                  dragAnchorStrategy: pointerDragAnchorStrategy,
                  onDragStarted: () {
                    if (settings.vibrationEnabled) {
                      EffectsService().lightImpact();
                    }
                    ref.read(twoPlayerProvider.notifier).startDrag(index);
                  },
                  onDragUpdate: (details) {
                    _updateHoverFromTouch(details.globalPosition, piece, state);
                  },
                  onDragEnd: (details) async {
                    await _handleDropFromTouch(state, piece, index);
                  },
                  feedback: Transform.translate(
                    offset: const Offset(0, kDragYOffset),
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, -0.5),
                      child: _buildDragFeedbackPiece(
                        piece,
                        settings.colorblindHighContrast,
                      ),
                    ),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.3,
                    child: _buildPieceWidget(
                      piece,
                      1.0,
                      settings.colorblindHighContrast,
                      slot,
                    ),
                  ),
                  child: GestureDetector(
                    onTap: () {
                      if (widget.mode.rotatePieces) {
                        ref.read(twoPlayerProvider.notifier).rotateDraggedPiece();
                      }
                    },
                    child: _buildPieceWidget(
                      piece,
                      1.0,
                      settings.colorblindHighContrast,
                      slot,
                    ),
                  ),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  void _updateHoverFromTouch(
    Offset globalTouchPos,
    BlockPiece piece,
    TwoPlayerGameState state,
  ) {
    final renderBox = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.attached || _currentCellSize <= 0) {
      return;
    }

    final effectivePos = globalTouchPos + const Offset(0, kDragYOffset);
    final localPos = renderBox.globalToLocal(effectivePos);

    final int col = ((localPos.dx / _currentCellSize) - (piece.width / 2.0))
        .round()
        .clamp(0, state.mode.gridColumns - piece.width);
    final int row = ((localPos.dy / _currentCellSize) - (piece.height / 2.0))
        .round()
        .clamp(0, state.mode.gridRows - piece.height);

    final canPlace = _canPlacePiece(piece, row, col, state);
    if (_hoveredRow != row ||
        _hoveredCol != col ||
        _hoveredPiece != piece ||
        _isValidHover != canPlace) {
      setState(() {
        _hoveredRow = row;
        _hoveredCol = col;
        _hoveredPiece = piece;
        _isValidHover = canPlace;
      });
    }
  }

  Widget _buildDragFeedbackPiece(BlockPiece piece, bool colorblind) {
    final cellSize = _currentCellSize > 0 ? _currentCellSize : 32.0;

    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: piece.width * cellSize,
        height: piece.height * cellSize,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int r = 0; r < piece.shape.length; r++)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (int c = 0; c < piece.shape[r].length; c++)
                    SizedBox(
                      width: cellSize,
                      height: cellSize,
                      child: piece.shape[r][c] == 1
                          ? Block3DCell(
                              colorIndex: piece.colorIndex,
                              colorblind: colorblind,
                            )
                          : null,
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleDropFromTouch(
    TwoPlayerGameState state,
    BlockPiece piece,
    int index,
  ) async {
    final targetRow = _hoveredRow;
    final targetCol = _hoveredCol;
    final isValid = _isValidHover;

    setState(() {
      _hoveredRow = null;
      _hoveredCol = null;
      _hoveredPiece = null;
      _isValidHover = false;
    });

    ref.read(twoPlayerProvider.notifier).endDrag();

    if (targetRow != null && targetCol != null && isValid) {
      if (_canPlacePiece(piece, targetRow, targetCol, state)) {
        await _placePiece(piece, targetRow, targetCol);
      }
    }
  }

  Widget _buildPieceWidget(
    BlockPiece piece,
    double scale,
    bool colorblind,
    double baseSlot,
  ) {
    final maxSize = baseSlot * scale;
    final innerBox = (maxSize - 8.0).clamp(20.0, double.infinity);
    final maxDim = max(max(piece.width, piece.height), 3);
    final cellSize = innerBox / maxDim;

    return Container(
      width: maxSize,
      height: maxSize,
      alignment: Alignment.center,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: piece.width * cellSize,
          height: piece.height * cellSize,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int r = 0; r < piece.shape.length; r++)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int c = 0; c < piece.shape[r].length; c++)
                      SizedBox(
                        width: cellSize,
                        height: cellSize,
                        child: piece.shape[r][c] == 1
                            ? Block3DCell(
                                colorIndex: piece.colorIndex,
                                colorblind: colorblind,
                                elevated: scale > 1.0,
                                skinId: ref.read(playerProvider).currentSkin,
                              )
                            : null,
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  bool _canPlacePiece(
    BlockPiece piece,
    int row,
    int col,
    TwoPlayerGameState state,
  ) {
    for (final cell in piece.occupiedCells) {
      final gridR = row + cell.x;
      final gridC = col + cell.y;

      if (gridR < 0 ||
          gridR >= state.mode.gridRows ||
          gridC < 0 ||
          gridC >= state.mode.gridColumns) {
        return false;
      }
      if (state.grid[gridR][gridC] != null) return false;
    }
    return true;
  }

  Future<void> _placePiece(BlockPiece piece, int row, int col) async {
    final settings = ref.read(settingsProvider);
    final notifier = ref.read(twoPlayerProvider.notifier);
    final state = ref.read(twoPlayerProvider);
    if (state == null) return;

    // Find the piece index
    int? pieceIndex;
    for (int i = 0; i < state.availablePieces.length; i++) {
      if (state.availablePieces[i]?.id == piece.id) {
        pieceIndex = i;
        break;
      }
    }

    if (pieceIndex != null) {
      // ── Capture state BEFORE placement ──
      final beforeP1Score = state.player1Score;
      final beforeP2Score = state.player2Score;
      final beforeP1Lines = state.player1LinesCleared;
      final beforeP2Lines = state.player2LinesCleared;
      final currentPlayer = state.currentPlayer;

      if (settings.vibrationEnabled) {
        EffectsService().mediumImpact();
      }
      await notifier.placePiece(pieceIndex, row, col);

      if (!mounted) return;

      // ── Read state AFTER placement ──
      final afterState = ref.read(twoPlayerProvider);
      if (afterState == null) return;

      final isP1 = currentPlayer == 1;
      final scoreDelta = isP1
          ? afterState.player1Score - beforeP1Score
          : afterState.player2Score - beforeP2Score;
      final linesDelta = isP1
          ? afterState.player1LinesCleared - beforeP1Lines
          : afterState.player2LinesCleared - beforeP2Lines;
      final currentCombo = isP1
          ? afterState.player1Combos
          : afterState.player2Combos;
      final totalLines = afterState.clearingRows.length +
          afterState.clearingCols.length;

      // ── Placement particle burst at piece drop center ──
      if (settings.showParticles) {
        final renderBox =
            _gridKey.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox != null && _currentCellSize > 0) {
          final pieceCenterX = (col + piece.width / 2.0) * _currentCellSize;
          final pieceCenterY = (row + piece.height / 2.0) * _currentCellSize;
          final globalPos = renderBox.localToGlobal(
            Offset(pieceCenterX, pieceCenterY),
          );
          final baseColor = BlockColors.get(
            piece.colorIndex,
            skinId: ref.read(playerProvider).currentSkin,
          );
          _particleController.emitAt(
            globalPos,
            color: baseColor,
            count: 10,
          );
        }
      }

      // ── Line clear effects ──
      if (totalLines > 0 || linesDelta > 0) {
        final effectiveLines = totalLines > 0 ? totalLines : linesDelta;

        // Audio with combo pitch escalation
        AudioService().playClearRowSound(combo: currentCombo);

        // Heavy haptic on line clears
        if (settings.vibrationEnabled) {
          EffectsService().heavyImpact();
        }

        // Screen shake for multi-line clears
        if (effectiveLines >= 2 && settings.showAnimations) {
          setState(() => _shakeTrigger++);
        }

        // Team-colored particle burst at grid center
        if (settings.showParticles) {
          final renderBox =
              _gridKey.currentContext?.findRenderObject() as RenderBox?;
          if (renderBox != null) {
            final center = renderBox.localToGlobal(
              Offset(renderBox.size.width / 2, renderBox.size.height / 2),
            );
            final teamColor = isP1
                ? const Color(0xFF3B82F6) // P1 Blue
                : const Color(0xFFEF4444); // P2 Red
            _particleController.emitAt(
              center,
              colors: [
                teamColor,
                Colors.amber,
                Colors.white,
              ],
              count: effectiveLines >= 3 ? 35 : (effectiveLines >= 2 ? 24 : 16),
            );
          }
        }

        // Dopamine badge for line clears
        final dopamineEvent = DopamineEvent.forTwoPlayer(
          playerNumber: currentPlayer,
          linesCleared: effectiveLines,
          scoreDelta: scoreDelta,
          combo: currentCombo,
        );
        setState(() => _activeDopamineEvent = dopamineEvent);
      } else if (scoreDelta > 0) {
        // Placement points dopamine (no line clear)
        final dopamineEvent = DopamineEvent.forTwoPlayer(
          playerNumber: currentPlayer,
          linesCleared: 0,
          scoreDelta: scoreDelta,
          combo: currentCombo,
        );
        setState(() => _activeDopamineEvent = dopamineEvent);
      }

      // ── Game over / Victory celebration ──
      if (afterState.isGameOver) {
        AudioService().stopBackgroundMusic();
        if (settings.vibrationEnabled) {
          EffectsService().heavyImpact();
        }
        AudioService().playTriumphantFanfare();

        // Screen-wide particle celebration blast
        if (settings.showParticles) {
          final screenSize = MediaQuery.sizeOf(context);
          _particleController.emitAt(
            Offset(screenSize.width / 2, screenSize.height * 0.35),
            colors: const [
              Color(0xFFFFD700),
              Color(0xFF3B82F6),
              Color(0xFFEF4444),
              Color(0xFFFF007A),
            ],
            count: 40,
          );
        }

        // Victory / draw dopamine
        setState(() {
          _activeDopamineEvent = DopamineEvent.twoPlayerVictory(
            winningPlayer: afterState.winner ?? 0,
          );
        });
      }
    }
  }

  void _confirmExit() {
    final state = ref.read(twoPlayerProvider);
    if (state == null || state.isGameOver) {
      _endGame();
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Game?'),
        content: const Text('The current game will be lost. Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _endGame();
            },
            child: const Text('Leave', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _endGame() {
    _timer?.cancel();
    ref.read(twoPlayerProvider.notifier).endGame();
    Navigator.pop(context);
  }

  void _showGameOverDialog(TwoPlayerGameState state) {
    final notifier = ref.read(twoPlayerProvider.notifier);
    final stats = [notifier.getEndGameStats(1), notifier.getEndGameStats(2)];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Record game stats (Player 1 is the local player)
    if (stats.isNotEmpty) {
      final userStats = stats[0];
      final xpEarned = (userStats.score ~/ 10) + (userStats.linesCleared * 5);
      final isBoardEmpty = state.grid.every(
        (row) => row.every((cell) => cell == null),
      );

      ref
          .read(playerProvider.notifier)
          .recordGame(
            modeId: 'two_player_${state.mode.id}',
            score: userStats.score,
            linesCleared: userStats.linesCleared,
            blocksPlaced: userStats.blocksPlaced,
            xpEarned: xpEarned,
            maxCombo: userStats.maxCombo,
            perfectClear: isBoardEmpty,
          );
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfaceDark
            : AppColors.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Column(
          children: [
            // Trophy icon for winner
            if (state.winner != null && state.winner != 0)
              Icon(
                Icons.emoji_events,
                size: 48,
                color: state.winner == 1 ? Colors.blue : Colors.red,
              ),
            if (state.winner == 0)
              const Icon(Icons.handshake, size: 48, color: Colors.amber),
            const SizedBox(height: 8),
            Text(
              state.winnerText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: state.winner == 1
                    ? Colors.blue
                    : state.winner == 2
                    ? Colors.red
                    : AppColors.primary,
              ),
            ),
            if (state.endReason == 'score')
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Reached 100 points first! 🎉',
                  style: TextStyle(
                    fontSize: 14,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            if (_difficultyLevel > 1)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Difficulty Level $_difficultyLevel',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.orange,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Player 1 stats
            _buildPlayerStatsCard(stats[0]),
            const SizedBox(height: 12),
            // Player 2 stats
            _buildPlayerStatsCard(stats[1]),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _endGame();
            },
            icon: const Icon(Icons.exit_to_app, size: 18),
            label: const Text('Exit'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _difficultyLevel++;
              // Scale difficulty: reduce maxTurns and optionally add time pressure
              _maxTurns = (20 - (_difficultyLevel - 1) * 2).clamp(6, 20);
              final newTimeLimit = _difficultyLevel >= 3
                  ? (60 - (_difficultyLevel - 3) * 10).clamp(20, 60)
                  : null;
              _currentMode = GameMode(
                id: _currentMode.id,
                name: _currentMode.name,
                description: _currentMode.description,
                gridColumns: _currentMode.gridColumns,
                gridRows: _currentMode.gridRows,
                clearRows: _currentMode.clearRows,
                clearColumns: _currentMode.clearColumns,
                clearSquares: _currentMode.clearSquares,
                hasGravity: _currentMode.hasGravity,
                timeLimit: newTimeLimit,
                allowUndo: _currentMode.allowUndo,
                maxUndoCount: _currentMode.maxUndoCount,
                rotatePieces: _currentMode.rotatePieces,
                unlockLevel: _currentMode.unlockLevel,
                icon: _currentMode.icon,
                accentColor: _currentMode.accentColor,
              );
              setState(() => _showingGameOver = false);
              _startGame();
            },
            icon: const Icon(Icons.replay, size: 18),
            label: Text('Play Again (Lv ${_difficultyLevel + 1})'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _currentMode.accentColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerStatsCard(PlayerEndGameStats stats) {
    final isWinner = stats.isWinner;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isWinner
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isWinner ? Colors.green : Colors.grey,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Player ${stats.playerNumber}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (isWinner) ...[
                const SizedBox(width: 8),
                const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStat('Score', '${stats.score}'),
              _buildStat('Lines', '${stats.linesCleared}'),
              _buildStat('Blocks', '${stats.blocksPlaced}'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
