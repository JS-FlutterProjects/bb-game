import 'dart:math';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../utils/app_theme.dart';
import '../utils/block_colors.dart';
import '../utils/slide_route.dart';
import '../widgets/block_3d_cell.dart';
import '../widgets/instant_draggable.dart';
import 'home_screen.dart';
import 'game_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// TUTORIAL STEP MODEL
// ─────────────────────────────────────────────────────────────────────────────

class TutorialStep {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final bool waitForAction;
  final String? hint;

  const TutorialStep({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.waitForAction = false,
    this.hint,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// TUTORIAL SCREEN
// ─────────────────────────────────────────────────────────────────────────────

class TutorialScreen extends ConsumerStatefulWidget {
  const TutorialScreen({super.key});

  @override
  ConsumerState<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends ConsumerState<TutorialScreen>
    with TickerProviderStateMixin {
  // ── State ─────────────────────────────────────────────────────────────────
  int _stepIndex = 0;
  bool _showWelcome = true;
  bool _showCompletion = false;
  bool _gameStarted = false;
  bool _stepTransitioning = false;

  // Track progress
  int _linesCleared = 0;
  int _blocksPlaced = 0;

  // ── Animation controllers ─────────────────────────────────────────────────
  late final AnimationController _pulseCtrl;
  late final AnimationController _fingerCtrl;
  late final AnimationController _glowCtrl;
  late final AnimationController _stepBannerCtrl;

  // ── Tutorial pieces ───────────────────────────────────────────────────────
  late List<BlockPiece> _tutorialPieces;

  // ── Steps ─────────────────────────────────────────────────────────────────
  final List<TutorialStep> _steps = const [
    TutorialStep(
      id: 'grid_intro',
      title: 'This is your grid',
      subtitle: 'Drag blocks here to fill rows & columns',
      icon: Icons.grid_on_rounded,
      accentColor: Color(0xFF6C63FF),
    ),
    TutorialStep(
      id: 'blocks_intro',
      title: 'Your blocks',
      subtitle: 'These are your pieces — drag one onto the grid',
      icon: Icons.widgets_rounded,
      accentColor: Color(0xFF00BFA5),
    ),
    TutorialStep(
      id: 'clear_line',
      title: 'Complete a line!',
      subtitle: 'Fill the gap to clear the row and score points',
      icon: Icons.auto_awesome_rounded,
      accentColor: Color(0xFFFFAB00),
      waitForAction: true,
      hint: 'Drag the single block into the empty cell',
    ),
    TutorialStep(
      id: 'well_done',
      title: 'Amazing! 🎉',
      subtitle: 'You cleared a line! That\'s how you score in Block Streak',
      icon: Icons.emoji_events_rounded,
      accentColor: Color(0xFFFF6D00),
    ),
    TutorialStep(
      id: 'practice',
      title: 'Your turn!',
      subtitle: 'Place a few blocks to get the hang of it',
      icon: Icons.sports_esports_rounded,
      accentColor: Color(0xFF2979FF),
      waitForAction: true,
      hint: 'Place 2 more blocks anywhere on the grid',
    ),
  ];

  TutorialStep get _step => _steps[_stepIndex];

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initPieces();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _fingerCtrl.dispose();
    _glowCtrl.dispose();
    _stepBannerCtrl.dispose();
    super.dispose();
  }

  void _initAnimations() {
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _fingerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _stepBannerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  void _initPieces() {
    _tutorialPieces = [
      BlockPiece(
        shape: const [
          [1],
        ],
        colorIndex: 0,
        id: 'tut_single_1',
      ),
      BlockPiece(
        shape: const [
          [1],
        ],
        colorIndex: 1,
        id: 'tut_single_2',
      ),
      BlockPiece(
        shape: const [
          [1],
        ],
        colorIndex: 2,
        id: 'tut_single_3',
      ),
    ];
  }

  // ── Tutorial flow ─────────────────────────────────────────────────────────

  Future<void> _startTutorial() async {
    await _setupGrid();
    setState(() {
      _showWelcome = false;
      _gameStarted = true;
    });
    _stepBannerCtrl.forward();
  }

  Future<void> _setupGrid() async {
    final notifier = ref.read(gameProvider.notifier);

    // 6x6 tutorial grid
    final grid = List<List<int?>>.generate(
      GameModes.tutorial.gridRows,
      (_) => List<int?>.generate(GameModes.tutorial.gridColumns, (_) => null),
    );

    // Pre-fill row 2 with 5/6 cells — one gap for the user to complete
    for (int c = 0; c < 5; c++) {
      grid[2][c] = 5; // purple-ish color
    }
    // Cell [2][5] is empty — the user drops a single block here

    notifier.startTutorialGame(grid, _tutorialPieces);
    await Future.delayed(const Duration(milliseconds: 50));
  }

  void _nextStep() {
    if (_stepTransitioning) return;
    _stepTransitioning = true;
    EffectsService().mediumImpact();

    _stepBannerCtrl.reverse().then((_) {
      if (!mounted) return;
      if (_stepIndex < _steps.length - 1) {
        setState(() {
          _stepIndex++;
          _stepTransitioning = false;
        });
        _stepBannerCtrl.forward();

        // Refresh pieces for the practice step
        if (_step.id == 'practice') {
          _refreshPracticePieces();
        }
      } else {
        _completeTutorial();
      }
    });
  }

  void _refreshPracticePieces() {
    final notifier = ref.read(gameProvider.notifier);
    notifier.setTutorialPieces([
      BlockPiece(
        shape: const [
          [1, 1],
        ],
        colorIndex: 0,
        id: 'tut_h2',
      ),
      BlockPiece(
        shape: const [
          [1],
          [1],
        ],
        colorIndex: 1,
        id: 'tut_v2',
      ),
      BlockPiece(
        shape: const [
          [1],
        ],
        colorIndex: 2,
        id: 'tut_s1',
      ),
    ]);
  }

  Future<void> _completeTutorial() async {
    final storage = StorageService();
    await storage.initialize();
    await storage.setTutorialCompleted(true);

    final settingsNotifier = ref.read(settingsProvider.notifier);
    await settingsNotifier.setTutorialCompleted(true);

    final playerNotifier = ref.read(playerProvider.notifier);
    await playerNotifier.addCoins(100);
    await playerNotifier.unlockAchievement('first_steps');

    EffectsService().vibrate();

    if (mounted) {
      setState(() => _showCompletion = true);
    }
  }

  void _skipTutorial() async {
    final storage = StorageService();
    await storage.initialize();
    await storage.setTutorialCompleted(true);

    final settingsNotifier = ref.read(settingsProvider.notifier);
    await settingsNotifier.setTutorialCompleted(true);

    final gameNotifier = ref.read(gameProvider.notifier);
    await gameNotifier.clearSavedGame();

    if (mounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
        (route) => false,
      );
    }
  }

  Future<void> _handleTutorialExit() async {
    final gameNotifier = ref.read(gameProvider.notifier);
    await gameNotifier.clearSavedGame();
    if (mounted) {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      }
    }
  }

  // ── Step completion checks ────────────────────────────────────────────────

  void _checkCompletion(GameState gs) {
    if (_stepTransitioning) return;

    switch (_step.id) {
      case 'clear_line':
        if (gs.linesCleared >= 1 && _linesCleared == 0) {
          _linesCleared = gs.linesCleared;
          EffectsService().heavyImpact();
          Future.delayed(const Duration(milliseconds: 600), _nextStep);
        }
        break;
      case 'practice':
        if (gs.blocksPlaced >= (_blocksPlaced + 2)) {
          EffectsService().heavyImpact();
          Future.delayed(const Duration(milliseconds: 600), _nextStep);
        }
        break;
    }
  }

  // ── Piece placement ───────────────────────────────────────────────────────

  bool _canPlace(BlockPiece piece, int row, int col, GameState gs) {
    for (final cell in piece.occupiedCells) {
      final r = row + cell.x;
      final c = col + cell.y;
      if (r < 0 || r >= gs.mode.gridRows || c < 0 || c >= gs.mode.gridColumns) {
        return false;
      }
      if (gs.grid[r][c] != null) return false;
    }
    return true;
  }

  Future<void> _placePiece(BlockPiece piece, int row, int col) async {
    final notifier = ref.read(gameProvider.notifier);
    final gs = ref.read(gameProvider);
    if (gs == null) return;

    int? idx;
    for (int i = 0; i < gs.availablePieces.length; i++) {
      if (gs.availablePieces[i]?.id == piece.id) {
        idx = i;
        break;
      }
    }
    if (idx != null) {
      if (_step.id == 'practice' && _blocksPlaced == 0) {
        _blocksPlaced = gs.blocksPlaced;
      }
      await notifier.placePiece(idx, row, col);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final gs = ref.watch(gameProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Check step completion reactively
    if (_step.waitForAction && gs != null && !_stepTransitioning) {
      Future.microtask(() => _checkCompletion(gs));
    }

    final bg = isDark ? const Color(0xFF0D0D1A) : const Color(0xFFF5F6FA);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleTutorialExit();
      },
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Stack(
            children: [
              // ── Main game layout ──
              if (!_showWelcome && !_showCompletion)
                _buildGameLayout(gs, isDark),

              // ── Spotlight overlay ──
              if (!_showWelcome && !_showCompletion && gs != null)
                _buildSpotlightOverlay(gs, isDark),

              // ── Welcome ──
              if (_showWelcome) _buildWelcome(isDark),

              // ── Completion ──
              if (_showCompletion) _buildCompletion(isDark),
            ],
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  GAME LAYOUT — Compact grid + pieces
  // ═════════════════════════════════════════════════════════════════════════

  Widget _buildGameLayout(GameState? gs, bool isDark) {
    if (gs == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // ── Top bar ──
        _buildTopBar(isDark),
        const SizedBox(height: 8),

        // ── Grid (compact) ──
        _buildGrid(gs, isDark),
        const SizedBox(height: 16),

        // ── Pieces tray ──
        _buildPiecesTray(gs, isDark),
      ],
    );
  }

  Widget _buildTopBar(bool isDark) {
    final textColor = isDark ? Colors.white : Colors.black87;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Close
          _iconBtn(Icons.close_rounded, () => _skipTutorial(), isDark),
          const SizedBox(width: 12),

          // Progress dots
          Expanded(child: _buildProgressDots(isDark)),

          const SizedBox(width: 12),

          // Skip
          TextButton(
            onPressed: _skipTutorial,
            child: Text(
              'Skip',
              style: TextStyle(
                color: textColor.withOpacity(0.5),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap, bool isDark) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: (isDark ? Colors.white : Colors.black).withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          size: 20,
          color: isDark ? Colors.white70 : Colors.black54,
        ),
      ),
    );
  }

  Widget _buildProgressDots(bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_steps.length, (i) {
        final isActive = i == _stepIndex;
        final isPast = i < _stepIndex;
        final color = isActive
            ? _step.accentColor
            : isPast
            ? _step.accentColor.withOpacity(0.4)
            : (isDark ? Colors.white12 : Colors.black12);

        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          width: isActive ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }

  // ── Grid ────────────────────────────────────────────────────────────────

  Widget _buildGrid(GameState gs, bool isDark) {
    final screenW = MediaQuery.of(context).size.width;
    // Keep grid compact — max 60% of screen width
    final gridMaxW = screenW * 0.58;
    final cols = gs.mode.gridColumns;
    final rows = gs.mode.gridRows;
    final cellSize = gridMaxW / cols;
    final gridW = cols * cellSize;
    final gridH = rows * cellSize;

    final shouldHighlightGrid =
        _step.id == 'grid_intro' ||
        _step.id == 'clear_line' ||
        _step.id == 'practice';

    return Center(
      child: AnimatedBuilder(
        animation: _glowCtrl,
        builder: (context, child) {
          final glowOpacity = shouldHighlightGrid
              ? 0.15 + _glowCtrl.value * 0.15
              : 0.0;

          return Container(
            width: gridW + 16,
            height: gridH + 16,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: shouldHighlightGrid
                  ? [
                      BoxShadow(
                        color: _step.accentColor.withOpacity(glowOpacity),
                        blurRadius: 28,
                        spreadRadius: 4,
                      ),
                    ]
                  : null,
            ),
            child: child,
          );
        },
        child: Container(
          width: gridW + 16,
          height: gridH + 16,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: shouldHighlightGrid
                  ? _step.accentColor.withOpacity(0.4)
                  : (isDark ? Colors.white10 : Colors.black.withOpacity(0.06)),
              width: shouldHighlightGrid ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: _buildGridCells(gs, cellSize, isDark),
        ),
      ),
    );
  }

  Widget _buildGridCells(GameState gs, double cellSize, bool isDark) {
    final cols = gs.mode.gridColumns;
    final rows = gs.mode.gridRows;

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
      ),
      itemCount: rows * cols,
      itemBuilder: (context, index) {
        final row = index ~/ cols;
        final col = index % cols;
        final colorIdx = gs.grid[row][col];

        // Highlight the empty cell during the "clear_line" step
        final isTargetCell =
            _step.id == 'clear_line' &&
            row == 2 &&
            col == 5 &&
            colorIdx == null;

        return DragTarget<BlockPiece>(
          onWillAcceptWithDetails: (details) =>
              _canPlace(details.data, row, col, gs),
          onAcceptWithDetails: (details) => _placePiece(details.data, row, col),
          builder: (context, candidateData, rejectedData) {
            final hovering = candidateData.isNotEmpty;
            final valid =
                hovering && _canPlace(candidateData.first!, row, col, gs);

            Color cellColor;
            if (colorIdx != null) {
              cellColor = _blockColor(colorIdx);
            } else if (hovering) {
              cellColor = valid
                  ? Colors.green.withOpacity(0.35)
                  : Colors.red.withOpacity(0.25);
            } else if (isTargetCell) {
              // Animated pulsing highlight for the target cell
              return AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (context, _) {
                  return Container(
                    margin: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      color: _step.accentColor.withOpacity(
                        0.15 + _pulseCtrl.value * 0.2,
                      ),
                      borderRadius: BorderRadius.circular(5),
                      border: Border.all(
                        color: _step.accentColor.withOpacity(
                          0.5 + _pulseCtrl.value * 0.3,
                        ),
                        width: 2,
                      ),
                    ),
                  );
                },
              );
            } else {
              cellColor = isDark
                  ? const Color(0xFF252540)
                  : const Color(0xFFF0F0F5);
            }

            return Container(
              margin: const EdgeInsets.all(1.5),
              decoration: BoxDecoration(
                color: cellColor,
                borderRadius: BorderRadius.circular(5),
              ),
              child: colorIdx != null
                  ? Block3DCell(colorIndex: colorIdx, margin: 0)
                  : null,
            );
          },
        );
      },
    );
  }

  Color _blockColor(int idx) {
    return BlockColors.get(idx);
  }

  // ── Pieces tray ─────────────────────────────────────────────────────────

  Widget _buildPiecesTray(GameState gs, bool isDark) {
    final shouldHighlight =
        _step.id == 'blocks_intro' ||
        _step.id == 'clear_line' ||
        _step.id == 'practice';

    return AnimatedBuilder(
      animation: _glowCtrl,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 24),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1A1A2E) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: shouldHighlight
                  ? _step.accentColor.withOpacity(0.3 + _glowCtrl.value * 0.15)
                  : (isDark ? Colors.white10 : Colors.black.withOpacity(0.06)),
              width: shouldHighlight ? 2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
              if (shouldHighlight)
                BoxShadow(
                  color: _step.accentColor.withOpacity(
                    0.08 + _glowCtrl.value * 0.08,
                  ),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(3, (i) {
              final piece = gs.availablePieces[i];
              if (piece == null) {
                return SizedBox(
                  width: 56,
                  height: 56,
                  child: Container(
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black).withOpacity(
                        0.04,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: Colors.green.withOpacity(0.4),
                      size: 24,
                    ),
                  ),
                );
              }
              return InstantDraggable<BlockPiece>(
                data: piece,
                onDragStarted: () => EffectsService().lightImpact(),
                feedback: Material(
                  color: Colors.transparent,
                  child: Transform.scale(
                    scale: 1.2,
                    child: _buildPieceWidget(piece, isDark, elevated: true),
                  ),
                ),
                childWhenDragging: Opacity(
                  opacity: 0.2,
                  child: _buildPieceWidget(piece, isDark),
                ),
                child: _buildPieceWidget(piece, isDark),
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildPieceWidget(
    BlockPiece piece,
    bool isDark, {
    bool elevated = false,
  }) {
    const maxSize = 56.0;
    final dim = max(piece.width, piece.height);
    final cellSz = maxSize / max(dim, 2);

    return Container(
      width: maxSize,
      height: maxSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: _blockColor(piece.colorIndex).withOpacity(0.4),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Block3DPiece(
          shape: piece.shape,
          colorIndex: piece.colorIndex,
          cellSize: cellSz,
          elevated: elevated,
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  SPOTLIGHT OVERLAY — instructional card + finger animation
  // ═════════════════════════════════════════════════════════════════════════

  Widget _buildSpotlightOverlay(GameState gs, bool isDark) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: _buildInstructionCard(isDark),
    );
  }

  Widget _buildInstructionCard(bool isDark) {
    final accent = _step.accentColor;

    return FadeTransition(
      opacity: _stepBannerCtrl,
      child: SlideTransition(
        position: Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
            .animate(
              CurvedAnimation(
                parent: _stepBannerCtrl,
                curve: Curves.easeOutCubic,
              ),
            ),
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E36) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accent.withOpacity(0.2), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(0.08),
                blurRadius: 24,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.4 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon + title row
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [accent, accent.withOpacity(0.7)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(_step.icon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _step.title,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Subtitle
              Text(
                _step.subtitle,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark
                      ? Colors.white.withOpacity(0.6)
                      : Colors.black54,
                ),
              ),

              // Hint chip
              if (_step.hint != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: accent.withOpacity(0.15)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lightbulb_rounded, color: accent, size: 16),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _step.hint!,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Action area
              if (_step.waitForAction)
                _buildWaitingIndicator(accent, isDark)
              else
                _buildNextButton(accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWaitingIndicator(Color accent, bool isDark) {
    return AnimatedBuilder(
      animation: _pulseCtrl,
      builder: (context, _) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: accent.withOpacity(0.05 + _pulseCtrl.value * 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: accent.withOpacity(0.15 + _pulseCtrl.value * 0.1),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Go ahead — try it!',
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNextButton(Color accent) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: _nextStep,
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: const Text(
          'Got it',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  WELCOME SCREEN
  // ═════════════════════════════════════════════════════════════════════════

  Widget _buildWelcome(bool isDark) {
    final textColor = isDark ? Colors.white : Colors.black87;
    final subtextColor = isDark ? Colors.white60 : Colors.black45;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(flex: 2),

          // Icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFFFF3366)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withOpacity(0.3),
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Image.asset(
                'assets/icon/bsp_icon.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.grid_view_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),

          Text(
            'Block Streak',
            style: TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: textColor,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Learn the basics in 30 seconds',
            style: TextStyle(
              fontSize: 16,
              color: subtextColor,
              fontWeight: FontWeight.w400,
            ),
          ),

          const SizedBox(height: 48),

          // Feature chips
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _featureChip(
                Icons.touch_app_rounded,
                'Drag',
                const Color(0xFF6C63FF),
              ),
              const SizedBox(width: 16),
              _featureChip(
                Icons.auto_awesome_rounded,
                'Clear',
                const Color(0xFFFFAB00),
              ),
              const SizedBox(width: 16),
              _featureChip(
                Icons.emoji_events_rounded,
                'Score',
                const Color(0xFFFF3366),
              ),
            ],
          ),

          const Spacer(flex: 2),

          // Start button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _startTutorial,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6C63FF),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Start Tutorial',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _skipTutorial,
            child: Text(
              'I already know how to play',
              style: TextStyle(
                fontSize: 14,
                color: subtextColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          const Spacer(flex: 1),
        ],
      ),
    );
  }

  Widget _featureChip(IconData icon, String label, Color color) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.15)),
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }

  // ═════════════════════════════════════════════════════════════════════════
  //  COMPLETION SCREEN
  // ═════════════════════════════════════════════════════════════════════════

  Widget _buildCompletion(bool isDark) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isDark
              ? [const Color(0xFF0D0D1A), const Color(0xFF1A1A2E)]
              : [const Color(0xFFF5F6FA), Colors.white],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 2),

                    // Trophy
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFAB00), Color(0xFFFF6D00)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFFFAB00).withOpacity(0.35),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.emoji_events_rounded,
                        color: Colors.white,
                        size: 52,
                      ),
                    ),
                    const SizedBox(height: 28),

                    Text(
                      'You\'re ready!',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : Colors.black87,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tutorial complete — go crush it!',
                      style: TextStyle(
                        fontSize: 15,
                        color: isDark ? Colors.white54 : Colors.black45,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Rewards
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: (isDark ? Colors.white : Colors.black)
                            .withOpacity(0.04),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: (isDark ? Colors.white : Colors.black)
                              .withOpacity(0.06),
                        ),
                      ),
                      child: Column(
                        children: [
                          _rewardRow(
                            Icons.monetization_on_rounded,
                            '+100 Coins',
                            const Color(0xFFFFAB00),
                            isDark,
                          ),
                          const SizedBox(height: 12),
                          _rewardRow(
                            Icons.workspace_premium_rounded,
                            'First Steps Badge',
                            const Color(0xFFFF3366),
                            isDark,
                          ),
                        ],
                      ),
                    ),

                    const Spacer(flex: 2),

                    // Play Classic — must start a fresh Classic session first.
                    // Without this, gameProvider still holds the tutorial 6×6 state while
                    // GameScreen lays out a Classic 10×10 board (grid stuck top-left).
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final gameNotifier = ref.read(gameProvider.notifier);
                          await gameNotifier.clearSavedGame();
                          // Start Classic before navigating so GameScreen never paints
                          // against leftover tutorial 6×6 state (causes cell RangeErrors
                          // → ErrorWidget Columns → huge bottom overflow).
                          gameNotifier.startGame(GameModes.classic);
                          if (!mounted) return;
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) =>
                                  GameScreen(mode: GameModes.classic),
                            ),
                            (route) => route.isFirst,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6C63FF),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Play Classic Mode',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          SlideFromRightRoute(page: const HomeScreen()),
                          (route) => false,
                        );
                      },
                      child: Text(
                        'Go to Home',
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white54 : Colors.black45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    const Spacer(flex: 1),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rewardRow(IconData icon, String text, Color color, bool isDark) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 14),
        Text(
          text,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white.withOpacity(0.8) : Colors.black87,
          ),
        ),
      ],
    );
  }
}
