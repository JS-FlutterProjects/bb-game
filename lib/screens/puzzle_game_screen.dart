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
import '../widgets/floating_combo_badge.dart';
import '../widgets/gameplay_coach_mark.dart';
import '../widgets/instant_draggable.dart';
import '../widgets/level_welcome_overlay.dart';
import '../widgets/screen_shake_wrapper.dart';
import '../widgets/tactile_particle_overlay.dart';

class PuzzleGameScreen extends ConsumerStatefulWidget {
  final PuzzleLevel level;

  const PuzzleGameScreen({super.key, required this.level});

  @override
  ConsumerState<PuzzleGameScreen> createState() => _PuzzleGameScreenState();
}

class _PuzzleGameScreenState extends ConsumerState<PuzzleGameScreen>
    with TickerProviderStateMixin {
  late AnimationController _clearAnimationController;
  String? _hintBlockId;
  (int, int)? _hintTargetPosition;
  Timer? _uiTimer;
  Timer? _hintTimer;
  bool _isCompletionDialogShowing = false;

  final GlobalKey _gridKey = GlobalKey();
  final TactileParticleController _particleController =
      TactileParticleController();
  int _shakeTrigger = 0;
  DopamineEvent? _activeDopamineEvent;
  double _currentCellSize = 0.0;
  int? _hoveredRow;
  int? _hoveredCol;
  PuzzleBlock? _hoveredBlock;
  bool _isValidHover = false;
  static const double kDragYOffset = -70.0;

  // Milestone & streak tracking for dopamine feedback
  int _consecutiveMatches = 0;
  bool _celebratedHalfway = false;
  bool _celebratedThreeQuarter = false;

  // Near-goal grid aura animation controller
  late AnimationController _nearGoalAuraController;

  @override
  void initState() {
    super.initState();
    AudioService().playBackgroundMusic();
    _clearAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _nearGoalAuraController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_startLevelAndShowCoachMark());
      }
    });
    _startUiTimer();
  }

  Future<void> _startLevelAndShowCoachMark() async {
    await _startLevel();
    if (!mounted) return;
    await showGameplayCoachMark(
      context: context,
      modeId: 'puzzle-picture',
      modeName: 'Puzzle Journey',
      hasBoosters: false,
    );
    if (!mounted) return;
    await showLevelWelcome(
      context: context,
      level: widget.level.levelNumber,
      accentColor: AppColors.primary,
    );
  }

  Future<void> _startLevel() async {
    await ref.read(puzzleLevelProvider.notifier).startLevel(widget.level);
  }

  /// Rebuilds once per second so the Time stat updates without requiring a gesture.
  void _startUiTimer() {
    _uiTimer?.cancel();
    _uiTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final state = ref.read(puzzleLevelProvider);
      if (state == null || state.isCompleted || state.isGameOver) {
        _uiTimer?.cancel();
        _uiTimer = null;
        return;
      }
      setState(() {});
    });
  }

  Future<void> _handleExit() async {
    final notifier = ref.read(puzzleLevelProvider.notifier);
    final puzzleState = ref.read(puzzleLevelProvider);
    if (puzzleState != null && !puzzleState.isCompleted) {
      await notifier.saveProgress();
    } else {
      await notifier.clearSavedPuzzle();
    }
    notifier.endPuzzle();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    // BGM continues across screen transitions — don't stop it here
    _uiTimer?.cancel();
    _hintTimer?.cancel();
    _clearAnimationController.dispose();
    _nearGoalAuraController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final puzzleState = ref.watch(puzzleLevelProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (puzzleState == null) {
      return Scaffold(
        backgroundColor: isDark
            ? AppColors.backgroundDark
            : AppColors.backgroundLight,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    // Handle level completion
    if (puzzleState.isCompleted && !_isCompletionDialogShowing) {
      _uiTimer?.cancel();
      _uiTimer = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showLevelCompleteDialog(puzzleState);
      });
    }

    final settings = ref.watch(settingsProvider);
    final player = ref.watch(playerProvider);
    final backgroundId = player.currentBackground;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _handleExit();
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
              onPressed: _handleExit,
            ),
            title: Column(
              children: [
                Text(
                  'Level ${widget.level.levelNumber}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                ),
                Text(
                  widget.level.description,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
            centerTitle: true,
            actions: [
              // Score display with pulse animation
              TweenAnimationBuilder<double>(
                key: ValueKey(puzzleState.score),
                tween: Tween<double>(begin: 1.25, end: 1.0),
                duration: const Duration(milliseconds: 320),
                curve: Curves.elasticOut,
                builder: (context, scale, child) {
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '${puzzleState.score}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Stack(
            fit: StackFit.expand,
            children: [
              Column(
                children: [
                  // Top video-style banner ad
                  const TopMediaBannerAd(),

                  // Stats bar
                  _buildStatsBar(puzzleState, isDark),

                  _buildObjectiveCard(puzzleState, isDark),

                  // Game grid with micro-shake wrapper
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, constraints) => Center(
                        child: ScreenShakeWrapper(
                          trigger: _shakeTrigger,
                          child: _buildGameGrid(
                            puzzleState,
                            settings,
                            isDark,
                            constraints.maxWidth,
                            constraints.maxHeight,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Controls
                  _buildControls(puzzleState, settings, isDark),
                ],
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

  Widget _buildStatsBar(PuzzleLevelState state, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          bottom: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem(
            icon: Icons.touch_app,
            value: '${state.movesUsed}',
            label: 'Moves',
            isDark: isDark,
          ),
          _buildStatItem(
            icon: Icons.palette_outlined,
            value: '${state.matchedCellCount}/${state.pattern.cells.length}',
            label: 'Matched',
            isDark: isDark,
          ),
          _buildStatItem(
            icon: Icons.stars_rounded,
            value: '${state.score}',
            label: 'Score',
            isDark: isDark,
          ),
          _buildStatItem(
            icon: Icons.timer,
            value: _formatTime(state.timeElapsed),
            label: 'Time',
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
    required bool isDark,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 20,
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: isDark
                ? AppColors.textPrimaryDark
                : AppColors.textPrimaryLight,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
        ),
      ],
    );
  }

  String _formatTime(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  Widget _buildObjectiveCard(PuzzleLevelState state, bool isDark) {
    final targetCount = state.pattern.cells.length;
    final matchedCells = state.matchedCellCount;
    final remaining = (targetCount - matchedCells).clamp(0, targetCount);
    final progress =
        targetCount == 0 ? 0.0 : (matchedCells / targetCount).clamp(0.0, 1.0);
    final isNearGoal = remaining <= 3 && remaining > 0 && !state.isCompleted;
    final isFinalPiece = remaining == 1 && !state.isCompleted;

    // Time calculations
    final speedTargetSec = state.level.timeTargetSeconds;
    final elapsedSec = state.timeElapsed.inSeconds;
    final remainingSec = (speedTargetSec - elapsedSec).clamp(0, speedTargetSec);
    final isSpeedTargetActive = elapsedSec <= speedTargetSec && !state.isCompleted;
    final isSpeedUrgent = isSpeedTargetActive && remainingSec <= 10;
    final speedProgress = (remainingSec / speedTargetSec).clamp(0.0, 1.0);

    // Moves calculations
    final maxMoves = state.level.maxMovesTarget;
    final movesUsed = state.movesUsed;
    final isMoveTargetMet = movesUsed <= maxMoves;

    final borderColor = isFinalPiece
        ? const Color(0xFFFF007A)
        : isNearGoal
        ? const Color(0xFFF59E0B)
        : AppColors.primary.withValues(alpha: 0.35);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: borderColor,
          width: isNearGoal ? 1.8 : 1.0,
        ),
        boxShadow: isNearGoal
            ? [
                BoxShadow(
                  color: borderColor.withValues(alpha: 0.25),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Mosaic Name + Level Star Objective Indicators + Score
          Row(
            children: [
              Icon(
                isFinalPiece
                    ? Icons.local_fire_department_rounded
                    : isNearGoal
                    ? Icons.flash_on_rounded
                    : Icons.auto_awesome_rounded,
                color: isFinalPiece
                    ? const Color(0xFFFF007A)
                    : isNearGoal
                    ? const Color(0xFFF59E0B)
                    : AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'RESTORE ${state.pattern.name.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isFinalPiece) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF007A), Color(0xFFFFB800)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'FINAL STEP!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ] else if (isNearGoal) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF59E0B),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$remaining LEFT!',
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                '${state.score} pts',
                style: TextStyle(
                  color: isNearGoal
                      ? const Color(0xFFF59E0B)
                      : AppColors.primary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Primary Progress Bar: Mosaic Restoration
          LayoutBuilder(
            builder: (context, barConstraints) {
              final barWidth = barConstraints.maxWidth;
              return Container(
                height: 7,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.cardDark
                      : AppColors.secondaryDark,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Stack(
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0.0, end: progress),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      builder: (context, animatedProgress, child) {
                        return Container(
                          width: (barWidth * animatedProgress).clamp(
                            0.0,
                            barWidth,
                          ),
                          height: 7,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(4),
                            gradient: LinearGradient(
                              colors: isFinalPiece
                                  ? const [
                                      Color(0xFFFF007A),
                                      Color(0xFFFFB800),
                                    ]
                                  : isNearGoal
                                  ? const [
                                      Color(0xFF0284C7),
                                      Color(0xFF38BDF8),
                                      Color(0xFF34D399),
                                    ]
                                  : const [
                                      AppColors.primary,
                                      AppColors.accentGreen,
                                    ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 6),

          // 3-Star Challenge Tasks Row: Move Mastery & Speed Runner Countdown
          Row(
            children: [
              // Task 1: Move Mastery Pill
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? (isMoveTargetMet
                            ? const Color(0xFF064E3B).withValues(alpha: 0.4)
                            : AppColors.cardDark)
                        : (isMoveTargetMet
                            ? const Color(0xFFD1FAE5)
                            : AppColors.secondaryDark.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isMoveTargetMet
                          ? const Color(0xFF10B981).withValues(alpha: 0.5)
                          : Colors.grey.withValues(alpha: 0.3),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.swap_calls_rounded,
                        size: 13,
                        color: isMoveTargetMet
                            ? const Color(0xFF10B981)
                            : Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          '$movesUsed/$maxMoves moves',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isMoveTargetMet
                                ? (isDark
                                    ? const Color(0xFF34D399)
                                    : const Color(0xFF065F46))
                                : Colors.grey,
                          ),
                        ),
                      ),
                      Text(
                        isMoveTargetMet ? '⭐' : '—',
                        style: const TextStyle(fontSize: 9),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Task 2: Speed Runner Countdown Timer
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? (isSpeedUrgent
                            ? const Color(0xFF881337).withValues(alpha: 0.5)
                            : isSpeedTargetActive
                            ? const Color(0xFF0C4A6E).withValues(alpha: 0.4)
                            : AppColors.cardDark)
                        : (isSpeedUrgent
                            ? const Color(0xFFFFE4E6)
                            : isSpeedTargetActive
                            ? const Color(0xFFE0F2FE)
                            : AppColors.secondaryDark.withValues(alpha: 0.5)),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSpeedUrgent
                          ? const Color(0xFFF43F5E)
                          : isSpeedTargetActive
                          ? const Color(0xFF0284C7).withValues(alpha: 0.5)
                          : Colors.grey.withValues(alpha: 0.3),
                      width: isSpeedUrgent ? 1.2 : 0.8,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isSpeedUrgent
                                ? Icons.local_fire_department_rounded
                                : Icons.timer_outlined,
                            size: 13,
                            color: isSpeedUrgent
                                ? const Color(0xFFF43F5E)
                                : isSpeedTargetActive
                                ? const Color(0xFF0284C7)
                                : Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              isSpeedTargetActive
                                  ? '${remainingSec}s left'
                                  : (state.isCompleted && state.completedWithinTimeTarget
                                      ? 'Time bonus!'
                                      : 'Standard pace'),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isSpeedUrgent
                                    ? const Color(0xFFF43F5E)
                                    : isSpeedTargetActive
                                    ? (isDark
                                        ? const Color(0xFF38BDF8)
                                        : const Color(0xFF0369A1))
                                    : Colors.grey,
                              ),
                            ),
                          ),
                          Text(
                            isSpeedTargetActive || (state.isCompleted && state.completedWithinTimeTarget)
                                ? '⭐'
                                : '—',
                            style: const TextStyle(fontSize: 9),
                          ),
                        ],
                      ),
                      if (isSpeedTargetActive) ...[
                        const SizedBox(height: 2),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(1),
                          child: LinearProgressIndicator(
                            value: speedProgress,
                            minHeight: 2,
                            backgroundColor: Colors.transparent,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isSpeedUrgent
                                  ? const Color(0xFFF43F5E)
                                  : const Color(0xFF0284C7),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),

          // Task 3: Curiosity Special Task (Color Affinity / Specific Pattern Task)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: state.specialTaskCompleted
                    ? [
                        const Color(0xFF8B5CF6).withValues(alpha: isDark ? 0.35 : 0.2),
                        const Color(0xFFEC4899).withValues(alpha: isDark ? 0.35 : 0.2),
                      ]
                    : [
                        (isDark ? AppColors.cardDark : Colors.grey.shade100)
                            .withValues(alpha: 0.7),
                        (isDark ? AppColors.cardDark : Colors.grey.shade100)
                            .withValues(alpha: 0.7),
                      ],
              ),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: state.specialTaskCompleted
                    ? const Color(0xFFEC4899).withValues(alpha: 0.6)
                    : Colors.purple.withValues(alpha: 0.25),
                width: state.specialTaskCompleted ? 1.0 : 0.6,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  state.specialTaskCompleted
                      ? Icons.verified_rounded
                      : Icons.diamond_outlined,
                  size: 13,
                  color: state.specialTaskCompleted
                      ? const Color(0xFFEC4899)
                      : const Color(0xFF8B5CF6),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    state.specialTaskCompleted
                        ? '${state.level.specialTaskName}: Mastered! (+50 pts)'
                        : '${state.level.specialTaskName}: Match all ${state.level.focusColorName} first (${state.focusColorMatchedCount}/${state.focusColorTargetCount})',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: state.specialTaskCompleted
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: state.specialTaskCompleted
                          ? (isDark
                              ? const Color(0xFFF472B6)
                              : const Color(0xFFBE185D))
                          : (isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (state.specialTaskCompleted)
                  const Text('💎', style: TextStyle(fontSize: 10)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGameGrid(
    PuzzleLevelState state,
    AppSettings settings,
    bool isDark,
    double availableWidth,
    double availableHeight,
  ) {
    final hintBlock = _hintBlockId == null
        ? null
        : state.blocks.where((block) => block.id == _hintBlockId).firstOrNull;
    final hintHasBottomCallout =
        hintBlock != null && hintBlock.row == state.level.gridRows - 1;
    final cellSize = _calculateCellSize(
      availableWidth,
      availableHeight - (hintHasBottomCallout ? 28 : 0),
    );
    final gridWidth = state.level.gridColumns * cellSize;
    final gridHeight = state.level.gridRows * cellSize;
    _currentCellSize = cellSize;
    final hintWidth = min(148.0, max(0.0, gridWidth - 8));
    final hintLeft = hintBlock == null
        ? 0.0
        : (4 + hintBlock.col * cellSize + cellSize / 2 - hintWidth / 2).clamp(
            4.0,
            gridWidth + 4 - hintWidth,
          );
    final hintTop = hintBlock == null
        ? 0.0
        : 4 + (hintBlock.row + 1) * cellSize;

    // Near-goal aura: compute remaining cells
    final totalTarget = state.pattern.cells.length;
    final matched = state.matchedCellCount;
    final remaining = (totalTarget - matched).clamp(0, totalTarget);

    // Aura color: Hot Pink for last piece, Amber for 2-3 remaining
    Color? auraColor;
    if (remaining == 1 && totalTarget > 0 && matched > 0) {
      auraColor = const Color(0xFFFF007A); // Hot Pink
    } else if (remaining <= 3 && remaining > 1 && matched > 0) {
      auraColor = const Color(0xFFF59E0B); // Amber
    }

    Widget gridContainer = Container(
      key: _gridKey,
      width: gridWidth + 8,
      height: gridHeight + 8 + (hintHasBottomCallout ? 26 : 0),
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
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Grid background
          GridView.builder(
            padding: const EdgeInsets.all(4),
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: state.level.gridColumns,
            ),
            itemCount: state.level.totalCells,
            itemBuilder: (context, index) {
              final row = index ~/ state.level.gridColumns;
              final col = index % state.level.gridColumns;

              return _buildGridCell(
                state,
                row,
                col,
                cellSize,
                settings,
                isDark,
              );
            },
          ),
          if (hintBlock != null)
            Positioned(
              left: hintLeft,
              top: hintTop,
              width: hintWidth,
              child: IgnorePointer(child: _buildHintCallout(isDark)),
            ),
        ],
      ),
    );

    // Wrap with animated near-goal aura when ≤3 pieces remaining
    if (auraColor != null) {
      final effectiveAuraColor = auraColor;
      return AnimatedBuilder(
        animation: _nearGoalAuraController,
        builder: (context, child) {
          final t = _nearGoalAuraController.value;
          final glowOpacity = 0.25 + 0.45 * t; // Breathes between 0.25–0.70
          final blurRadius = 12.0 + 18.0 * t; // Breathes between 12–30

          return Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: effectiveAuraColor.withValues(alpha: glowOpacity),
                  blurRadius: blurRadius,
                  spreadRadius: 2 + 4 * t,
                ),
                BoxShadow(
                  color: effectiveAuraColor.withValues(alpha: glowOpacity * 0.4),
                  blurRadius: blurRadius * 1.8,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: child,
          );
        },
        child: gridContainer,
      );
    }

    return gridContainer;
  }

  Widget _buildHintCallout(bool isDark) {
    final accent = isDark ? const Color(0xFFFFD166) : const Color(0xFF9A5B00);
    final surface = isDark ? const Color(0xFF172033) : const Color(0xFFFFFBEB);
    final text = isDark ? const Color(0xFFFFF8E7) : const Color(0xFF422006);

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.south_rounded, color: accent, size: 13),
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                'MOVE TO GLOWING CELL',
                maxLines: 1,
                style: TextStyle(
                  color: text,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.15,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGridCell(
    PuzzleLevelState state,
    int row,
    int col,
    double cellSize,
    AppSettings settings,
    bool isDark,
  ) {
    final block = state.getBlockAt(row, col);
    final targetColor = state.pattern.colorAt(row, col);
    final isCorrectTile =
        targetColor != null && block?.colorIndex == targetColor;
    final skinId = ref.read(playerProvider).currentSkin;

    // Check if this is a hint position
    final isHintTarget =
        settings.hintsEnabled &&
        _hintTargetPosition != null &&
        _hintTargetPosition!.$1 == row &&
        _hintTargetPosition!.$2 == col;
    final hintAccent = isDark
        ? const Color(0xFFFFD166)
        : const Color(0xFF9A5B00);
    final targetAccent = isDark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    return DragTarget<PuzzleBlock>(
      onWillAcceptWithDetails: (details) {
        return false;
      },
      builder: (context, candidateData, rejectedData) {
        final isHovered =
            _hoveredBlock != null && _hoveredRow == row && _hoveredCol == col;
        final isValidTarget = isHovered && _isValidHover;
        final highlightColor = isHovered
            ? (isValidTarget
                  ? Colors.green.withValues(alpha: 0.3)
                  : Colors.red.withValues(alpha: 0.3))
            : isHintTarget
            ? hintAccent.withValues(alpha: isDark ? 0.3 : 0.18)
            : targetColor == null
            ? null
            : isCorrectTile
            ? Colors.green.withValues(alpha: 0.22)
            : BlockColors.get(
                targetColor,
                colorblind: settings.colorblindHighContrast,
                skinId: skinId,
              ).withValues(alpha: 0.18);

        final isMatchingHover = isHovered &&
            isValidTarget &&
            targetColor != null &&
            _hoveredBlock?.colorIndex == targetColor;

        // Determine if a placed block is mismatched (wrong color on a target cell)
        final isMismatchedBlock =
            block != null && targetColor != null && block.colorIndex != targetColor;

        return Block3DCell(
          colorIndex: null,
          colorblind: settings.colorblindHighContrast,
          isDark: isDark,
          skinId: skinId,
          isHighlighted: isHovered,
          highlightColor: highlightColor,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ── Layer 1: Ghost Target Underlay ──
              // Blueprint color is ALWAYS visible, even under placed blocks.
              // When a block is placed on this cell, it renders with an inset so
              // the target frame peeks around it.
              if (targetColor != null)
                Positioned.fill(
                  child: Opacity(
                    opacity: block != null
                        ? (isCorrectTile ? 0.28 : 0.38)
                        : 0.24,
                    child: Block3DCell(
                      colorIndex: targetColor,
                      colorblind: settings.colorblindHighContrast,
                      isDark: isDark,
                      margin: 2,
                      skinId: skinId,
                    ),
                  ),
                ),

              // ── Layer 2: Target Blueprint Frame ──
              // Visible around mismatched blocks so the player sees what
              // color SHOULD go here.
              if (isMismatchedBlock)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: BlockColors.get(
                            targetColor,
                            colorblind: settings.colorblindHighContrast,
                            skinId: skinId,
                          ).withValues(alpha: 0.65),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ),

              // ── Layer 3: Placed Block ──
              // Renders BEFORE the projected ghost so the ghost overlays
              // on top. Fades when hovered so the incoming projection is
              // clearly visible.
              if (block != null)
                Opacity(
                  opacity: isHovered ? 0.18 : 1.0,
                  child: Padding(
                    padding: EdgeInsets.all(isMismatchedBlock ? 3.5 : 0),
                    child: _buildDraggableBlock(
                        block, cellSize, settings, isDark, state),
                  ),
                ),

              // ── Layer 4: Mismatched Block Target Color Pip ──
              // Small glowing indicator showing what color belongs here
              if (isMismatchedBlock && !isHovered)
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: IgnorePointer(
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: BlockColors.get(
                          targetColor,
                          colorblind: settings.colorblindHighContrast,
                          skinId: skinId,
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.7),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: BlockColors.get(
                              targetColor,
                              colorblind: settings.colorblindHighContrast,
                              skinId: skinId,
                            ).withValues(alpha: 0.6),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── Layer 5: Projected Ghost Block ──
              // Live projection ON TOP of any placed block so the player
              // sees exactly what the cell would look like after drop.
              if (isHovered && isValidTarget && _hoveredBlock != null)
                Opacity(
                  opacity: 0.72,
                  child: Transform.scale(
                    scale: 0.94,
                    child: Block3DCell(
                      colorIndex: _hoveredBlock!.colorIndex,
                      colorblind: settings.colorblindHighContrast,
                      isDark: isDark,
                      elevated: true,
                      margin: 2,
                      skinId: skinId,
                    ),
                  ),
                ),

              // ── Layer 6: Hover Match Ring ──
              // Glows green when the hovered block matches the target color
              if (isMatchingHover)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: Colors.greenAccent,
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.greenAccent.withValues(alpha: 0.55),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // ── Layer 7: Checkmark Badge on Correctly Matched Tiles ──
              if (isCorrectTile && !isHovered)
                Positioned(
                  top: 2,
                  right: 2,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.all(1.5),
                      decoration: BoxDecoration(
                        color: Colors.greenAccent.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.greenAccent.withValues(alpha: 0.6),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check,
                        size: 9,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ),

              // ── Layer 8: Hint Target Callout Border ──
              if (isHintTarget)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      margin: const EdgeInsets.all(1),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: targetAccent, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: targetAccent.withValues(alpha: 0.35),
                            blurRadius: 7,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDraggableBlock(
    PuzzleBlock block,
    double cellSize,
    AppSettings settings,
    bool isDark,
    PuzzleLevelState state,
  ) {
    final isHint = _hintBlockId == block.id;

    final blockWidget = Block3DCell(
      colorIndex: block.colorIndex,
      colorblind: settings.colorblindHighContrast,
      margin: 2,
      elevated: isHint,
      skinId: ref.read(playerProvider).currentSkin,
    );

    // Wrap with lock icon or hint border if needed
    final wrappedBlock = Stack(
      children: [
        blockWidget,
        if (isHint)
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFFFD166)
                      : const Color(0xFF9A5B00),
                  width: 2.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color:
                        (isDark
                                ? const Color(0xFFFFD166)
                                : const Color(0xFF9A5B00))
                            .withValues(alpha: isDark ? 0.4 : 0.22),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ),
        if (block.isLocked)
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                border: Border.all(color: Colors.grey, width: 2),
              ),
              child: const Center(
                child: Icon(Icons.lock, size: 12, color: Colors.white54),
              ),
            ),
          ),
      ],
    );

    if (block.isLocked) {
      return wrappedBlock;
    }

    return InstantDraggable<PuzzleBlock>(
      data: block,
      dragAnchorStrategy: pointerDragAnchorStrategy,
      onDragStarted: () {
        ref.read(puzzleLevelProvider.notifier).startDrag(block.id);
        if (settings.vibrationEnabled) {
          EffectsService().lightImpact();
        }
      },
      onDragUpdate: (details) {
        _updateHoverFromTouch(details.globalPosition, block, state);
      },
      onDragEnd: (details) async {
        await _handleDropFromTouch(block);
      },
      feedback: Transform.translate(
        offset: const Offset(0, kDragYOffset),
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: SizedBox(
            width: cellSize - 4,
            height: cellSize - 4,
            child: Block3DCell(
              colorIndex: block.colorIndex,
              colorblind: settings.colorblindHighContrast,
              elevated: true,
              margin: 0,
              skinId: ref.read(playerProvider).currentSkin,
            ),
          ),
        ),
      ),
      childWhenDragging: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: BlockColors.get(
            block.colorIndex,
            colorblind: settings.colorblindHighContrast,
            skinId: ref.read(playerProvider).currentSkin,
          ).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
      ),
      child: wrappedBlock,
    );
  }

  double _calculateCellSize(double availableWidth, double availableHeight) {
    final maxGridWidth = availableWidth - 48;
    final maxGridHeight = availableHeight - 8;

    final cellFromWidth = maxGridWidth / widget.level.gridColumns;
    final cellFromHeight = maxGridHeight / widget.level.gridRows;

    return min(cellFromWidth, cellFromHeight).clamp(16.0, 56.0);
  }

  Widget _buildControls(
    PuzzleLevelState state,
    AppSettings settings,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildControlButton(
              icon: Icons.lightbulb_outline,
              label: 'Hint',
              onTap: settings.hintsEnabled ? _showHint : null,
              isDark: isDark,
              isEnabled: settings.hintsEnabled,
            ),
            _buildControlButton(
              icon: Icons.refresh,
              label: 'Restart',
              onTap: _restartLevel,
              isDark: isDark,
            ),
            _buildControlButton(
              icon: Icons.skip_next,
              label: 'Skip',
              onTap: state.isCompleted ? _nextLevel : null,
              isDark: isDark,
              isEnabled: state.isCompleted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    required bool isDark,
    bool isEnabled = true,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isEnabled
              ? (isDark
                    ? AppColors.cardDark
                    : AppColors.secondaryDark.withValues(alpha: 0.8))
              : (isDark
                    ? AppColors.surfaceDark.withValues(alpha: 0.6)
                    : AppColors.secondary.withValues(alpha: 0.7)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isEnabled
                  ? (isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight)
                  : Colors.grey,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isEnabled
                    ? (isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight)
                    : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHint() {
    final settings = ref.read(settingsProvider);
    final hint = ref.read(puzzleLevelProvider.notifier).getHint();
    if (hint != null) {
      _hintTimer?.cancel();
      setState(() {
        _hintBlockId = hint.$1;
        _hintTargetPosition = (hint.$2, hint.$3);
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Place the highlighted tile on its glowing pattern cell.',
            ),
            duration: Duration(seconds: 4),
          ),
        );

      _hintTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) {
          setState(() {
            _hintBlockId = null;
            _hintTargetPosition = null;
          });
        }
      });

      if (settings.vibrationEnabled) {
        EffectsService().mediumImpact();
      }
    } else {
      // Show "no hint available" message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No hint is available right now. Try matching a tile to a ghost cell.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _restartLevel() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restart Level?'),
        content: const Text('Your current progress will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              _isCompletionDialogShowing = false;
              _clearHint();
              AudioService().playBackgroundMusic();
              ref.read(puzzleLevelProvider.notifier).restartLevel();
              _startUiTimer();
              if (mounted) {
                await showLevelWelcome(
                  context: context,
                  level: widget.level.levelNumber,
                  accentColor: AppColors.primary,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Restart'),
          ),
        ],
      ),
    );
  }

  void _nextLevel() {
    _isCompletionDialogShowing = false;
    final nextLevel = PuzzleLevelFactory.generateLevel(
      widget.level.levelNumber + 1,
    );
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => PuzzleGameScreen(level: nextLevel)),
    );
  }

  Future<void> _exitPuzzleToHome() async {
    final notifier = ref.read(puzzleLevelProvider.notifier);
    await notifier.clearSavedPuzzle();
    if (!mounted) return;
    notifier.endPuzzle();
    // Screen context — dialog builder context is invalid after the dialog pops.
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showLevelCompleteDialog(PuzzleLevelState state) {
    if (_isCompletionDialogShowing) return;
    _isCompletionDialogShowing = true;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    AudioService().stopBackgroundMusic();
    AudioService().playTriumphantFanfare();
    EffectsService().heavyImpact();
    final renderBox = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null && renderBox.attached) {
      final center =
          renderBox.localToGlobal(renderBox.size.center(Offset.zero));
      _particleController.emitAt(
        center,
        colors: const [
          Colors.amber,
          Colors.amberAccent,
          Colors.greenAccent,
          Colors.pinkAccent,
          Colors.cyanAccent,
          Colors.white,
        ],
        count: 36,
      );
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: isDark
            ? AppColors.surfaceDark
            : AppColors.surfaceLight,
        title: Row(
          children: [
            Icon(Icons.emoji_events, color: Colors.amber, size: 32),
            const SizedBox(width: 12),
            Text(
              'Level Complete!',
              style: TextStyle(
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 3-Star Rating display
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (index) {
                  final starRating = _calculateStarRating(state);
                  final isFilled = index < starRating;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(
                      isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: isFilled ? Colors.amber : Colors.grey.withValues(alpha: 0.4),
                      size: 38,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 10),
              Text(
                '${state.score} PTS EARNED!',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 12),

              // Detailed 3-Star Objectives Accomplished Checklist
              _buildObjectiveChecklistRow(
                icon: Icons.brush_rounded,
                title: 'Mosaic Restored',
                detail: '${state.pattern.name} solved',
                isCompleted: true,
                isDark: isDark,
              ),
              _buildObjectiveChecklistRow(
                icon: Icons.swap_calls_rounded,
                title: 'Move Mastery',
                detail: '${state.movesUsed} / ${state.level.maxMovesTarget} moves',
                isCompleted: state.isMoveTargetMet,
                isDark: isDark,
              ),
              _buildObjectiveChecklistRow(
                icon: Icons.timer_outlined,
                title: 'Speed Runner',
                detail: '${_formatTime(state.timeElapsed)} / ${_formatTime(Duration(seconds: state.level.timeTargetSeconds))}',
                isCompleted: state.isTimeTargetMet,
                isDark: isDark,
              ),
              if (state.specialTaskCompleted)
                _buildObjectiveChecklistRow(
                  icon: Icons.diamond_rounded,
                  title: state.level.specialTaskName,
                  detail: 'Special Affinity Bonus (+50 pts)',
                  isCompleted: true,
                  isDark: isDark,
                  isBonus: true,
                ),

              // Next Level Curiosity Teaser
              Builder(
                builder: (context) {
                  final nextLevel = PuzzleLevelFactory.generateLevel(
                    widget.level.levelNumber + 1,
                  );
                  return Container(
                    margin: const EdgeInsets.only(top: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.cardDark
                          : AppColors.secondaryDark.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.travel_explore_rounded,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'NEXT DISCOVERY • LEVEL ${nextLevel.levelNumber}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${PuzzlePatternFactory.nameForLevel(nextLevel.levelNumber)} Mosaic • ${nextLevel.gridSize}x${nextLevel.gridSize} • ${nextLevel.colorCount} Colors',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimaryLight,
                          ),
                        ),
                        Text(
                          'Goal: Solve within <= ${nextLevel.maxMovesTarget} moves',
                          style: TextStyle(
                            fontSize: 10,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondaryLight,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: _exitPuzzleToHome, child: const Text('Exit')),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              _restartLevel();
            },
            icon: const Icon(Icons.replay_rounded, size: 16),
            label: const Text('Comeback ↺'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _nextLevel();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Next Level 🚀'),
          ),
        ],
      ),
    );

    // Save level completion to player profile
    _recordLevelCompletion(state);
  }

  Widget _buildObjectiveChecklistRow({
    required IconData icon,
    required String title,
    required String detail,
    required bool isCompleted,
    required bool isDark,
    bool isBonus = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(
            isCompleted ? Icons.check_circle_rounded : Icons.cancel_outlined,
            color: isBonus
                ? const Color(0xFFEC4899)
                : isCompleted
                ? const Color(0xFF10B981)
                : Colors.grey.withValues(alpha: 0.6),
            size: 16,
          ),
          const SizedBox(width: 8),
          Icon(
            icon,
            size: 14,
            color: isDark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$title: $detail',
              style: TextStyle(
                fontSize: 11,
                fontWeight: isCompleted ? FontWeight.w700 : FontWeight.w500,
                color: isBonus
                    ? const Color(0xFFEC4899)
                    : isCompleted
                    ? (isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight)
                    : Colors.grey,
              ),
            ),
          ),
          if (isCompleted && !isBonus)
            const Text('⭐', style: TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  Future<void> _recordLevelCompletion(PuzzleLevelState state) async {
    final playerNotifier = ref.read(playerProvider.notifier);

    // Calculate star rating based on objectives met
    final starRating = _calculateStarRating(state);

    // Record the puzzle level completion
    await playerNotifier.recordPuzzleLevelCompletion(
      levelNumber: widget.level.levelNumber,
      score: state.score,
      starRating: starRating,
      linesCleared: 0,
      blocksPlaced: state.movesUsed,
    );

    // Award XP for completing the level
    final baseXp = 50;
    final bonusXp = state.score ~/ 10;
    final starBonus = starRating * 10;
    final totalXp = baseXp + bonusXp + starBonus;

    await playerNotifier.addXp(totalXp);
  }

  int _calculateStarRating(PuzzleLevelState state) {
    return state.calculatedStarRating;
  }

  bool _canMoveBlock(
    PuzzleBlock block,
    int row,
    int col,
    PuzzleLevelState state,
  ) {
    if (block.row == row && block.col == col) return false;
    final targetBlock = state.getBlockAt(row, col);
    if (targetBlock != null && targetBlock.isLocked) return false;
    return true;
  }

  void _updateHoverFromTouch(
    Offset globalTouchPos,
    PuzzleBlock block,
    PuzzleLevelState puzzleState,
  ) {
    final renderBox = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.attached || _currentCellSize <= 0) {
      return;
    }

    final effectivePos = globalTouchPos + const Offset(0, kDragYOffset);
    final localPos = renderBox.globalToLocal(effectivePos);

    final double blockWidthPx = _currentCellSize;
    final double blockHeightPx = _currentCellSize;

    final double topLeftX =
        localPos.dx - (blockWidthPx / 2) + (_currentCellSize / 2);
    final double topLeftY =
        localPos.dy - (blockHeightPx / 2) + (_currentCellSize / 2);

    final int col = (topLeftX / _currentCellSize).round().clamp(
      0,
      puzzleState.level.gridColumns - 1,
    );
    final int row = (topLeftY / _currentCellSize).round().clamp(
      0,
      puzzleState.level.gridRows - 1,
    );

    final canPlace = _canMoveBlock(block, row, col, puzzleState);
    if (_hoveredRow != row ||
        _hoveredCol != col ||
        _hoveredBlock != block ||
        _isValidHover != canPlace) {
      setState(() {
        _hoveredRow = row;
        _hoveredCol = col;
        _hoveredBlock = block;
        _isValidHover = canPlace;
      });
    }
  }

  Future<void> _handleDropFromTouch(PuzzleBlock block) async {
    final targetRow = _hoveredRow;
    final targetCol = _hoveredCol;
    final isValid = _isValidHover;

    setState(() {
      _hoveredRow = null;
      _hoveredCol = null;
      _hoveredBlock = null;
      _isValidHover = false;
    });

    ref.read(puzzleLevelProvider.notifier).endDrag();

    if (targetRow != null && targetCol != null && isValid) {
      _clearHint();

      final beforeState = ref.read(puzzleLevelProvider);
      final prevMatched = beforeState?.matchedCellCount ?? 0;
      final totalTarget = beforeState?.pattern.cells.length ?? 0;

      await ref
          .read(puzzleLevelProvider.notifier)
          .moveBlock(block.id, targetRow, targetCol);

      final afterState = ref.read(puzzleLevelProvider);
      final newMatched = afterState?.matchedCellCount ?? 0;
      final remaining = (totalTarget - newMatched).clamp(0, totalTarget);

      if (newMatched > prevMatched) {
        // ── Streak tracking ──
        _consecutiveMatches++;

        // 1. Audio pitch escalation using streak count
        AudioService().playClearRowSound(combo: _consecutiveMatches);
        EffectsService().mediumImpact();

        // 2. Tactile Particle Burst at the matched cell location
        final renderBox =
            _gridKey.currentContext?.findRenderObject() as RenderBox?;
        if (renderBox != null && renderBox.attached && _currentCellSize > 0) {
          final localCellCenter = Offset(
            4.0 + (targetCol + 0.5) * _currentCellSize,
            4.0 + (targetRow + 0.5) * _currentCellSize,
          );
          final globalCellCenter = renderBox.localToGlobal(localCellCenter);
          final colorSwatch = BlockColors.get(
            block.colorIndex,
            skinId: ref.read(playerProvider).currentSkin,
          );

          // Escalating particle count: more particles for higher streaks
          final particleCount = (24 + _consecutiveMatches * 4).clamp(24, 48);
          _particleController.emitAt(
            globalCellCenter,
            colors: [
              colorSwatch,
              Colors.amber,
              Colors.greenAccent,
              Colors.white,
            ],
            count: particleCount,
          );

          // ── Milestone celebrations at grid center ──
          final gridCenter = renderBox.localToGlobal(Offset(
            4.0 + (afterState!.level.gridColumns / 2) * _currentCellSize,
            4.0 + (afterState.level.gridRows / 2) * _currentCellSize,
          ));

          final progressPercent = totalTarget > 0
              ? (newMatched / totalTarget * 100).round()
              : 0;

          // Compute whether we just crossed a milestone (before setting flags)
          final justCrossedHalfway =
              !_celebratedHalfway && progressPercent >= 50;
          final justCrossedThreeQuarter =
              !_celebratedThreeQuarter && progressPercent >= 75;

          // 50% milestone
          if (justCrossedHalfway) {
            _celebratedHalfway = true;
            _particleController.emitAt(
              gridCenter,
              colors: [
                Colors.amber,
                Colors.orangeAccent,
                Colors.yellow,
                Colors.white,
              ],
              count: 32,
            );
          }

          // 75% milestone
          if (justCrossedThreeQuarter) {
            _celebratedThreeQuarter = true;
            _particleController.emitAt(
              gridCenter,
              colors: [
                Colors.purpleAccent,
                Colors.cyanAccent,
                Colors.pinkAccent,
                Colors.white,
              ],
              count: 40,
            );
            EffectsService().heavyImpact();
          }
        }

        final newlyUnlockedSpecialTask =
            afterState?.specialTaskCompleted == true &&
            beforeState?.specialTaskCompleted != true;

        // Recompute for dopamine event selection
        final milestonePercent = totalTarget > 0
            ? (newMatched / totalTarget * 100).round()
            : 0;
        final justHitHalfway =
            _celebratedHalfway &&
            milestonePercent >= 50 &&
            (prevMatched / totalTarget * 100).round() < 50;
        final justHitThreeQuarter =
            _celebratedThreeQuarter &&
            milestonePercent >= 75 &&
            (prevMatched / totalTarget * 100).round() < 75;

        // 3. Screen Micro-shake and Instant Dopamine Feedback
        setState(() {
          _shakeTrigger++;
          if (remaining == 0) {
            _activeDopamineEvent = DopamineEvent.puzzleSolved();
          } else if (newlyUnlockedSpecialTask) {
            _activeDopamineEvent = DopamineEvent.puzzleSpecialTask(
              taskName: afterState!.level.specialTaskName,
            );
          } else if (justHitThreeQuarter) {
            _activeDopamineEvent = DopamineEvent.puzzleMilestone(
              title: 'HOME STRETCH! ⚡',
              percent: 75,
            );
          } else if (justHitHalfway) {
            _activeDopamineEvent = DopamineEvent.puzzleMilestone(
              title: 'HALFWAY THERE! 🌟',
              percent: 50,
            );
          } else if (remaining <= 3) {
            _activeDopamineEvent = DopamineEvent.puzzleNearGoal(
              remaining: remaining,
              matchedCount: newMatched,
              total: totalTarget,
            );
          } else if (_consecutiveMatches >= 3) {
            // Streak celebration for 3+ consecutive matches
            _activeDopamineEvent = DopamineEvent.puzzleMatch(
              matchedCount: newMatched,
              total: totalTarget,
              streak: _consecutiveMatches,
            );
          } else {
            _activeDopamineEvent = DopamineEvent.puzzleMatch(
              matchedCount: newMatched,
              total: totalTarget,
            );
          }
        });
      } else {
        // No new match — reset streak
        _consecutiveMatches = 0;
      }
    }
  }

  void _clearHint() {
    _hintTimer?.cancel();
    if (_hintBlockId == null && _hintTargetPosition == null) return;
    setState(() {
      _hintBlockId = null;
      _hintTargetPosition = null;
    });
  }
}
