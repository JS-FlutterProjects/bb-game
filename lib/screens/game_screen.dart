import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../utils/app_theme.dart';
import '../utils/app_backgrounds.dart';
import '../utils/game_theme_config.dart';
import '../utils/thematic_grid_matrix.dart';
import '../widgets/widgets.dart';
import '../widgets/gameplay_coach_mark.dart';
import 'shop_screen.dart';

class GameScreen extends ConsumerStatefulWidget {
  final GameMode mode;
  final bool isDailyChallenge;
  final bool isResumed;

  const GameScreen({
    super.key,
    required this.mode,
    this.isDailyChallenge = false,
    this.isResumed = false,
  });

  @override
  ConsumerState<GameScreen> createState() => GameScreenState();
}

class GameScreenState extends ConsumerState<GameScreen>
    with TickerProviderStateMixin {
  // Drag state
  int? _draggedPieceIndex;

  // Power-up inventory
  Map<String, int> _powerUps = {};
  bool _powerUpsLoaded = false;

  // Active power-up mode
  String? _activePowerUp;

  // Guard: prevent Game Over dialog from firing multiple times
  bool _gameOverShown = false;
  bool _reviveModalActive = false;
  bool _bombDiscoveryActive = false;
  bool _doubleCoinsClaimed = false;
  bool _doubleCoinsInProgress = false;
  String? _trialThemeId;

  // Screen shake and tactile particles
  int _shakeTrigger = 0;
  final TactileParticleController _particleController =
      TactileParticleController();

  /// Wall-clock start for survival / duration challenges
  DateTime _sessionStartedAt = DateTime.now();

  // Animation controllers
  late AnimationController _placementController;
  late AnimationController _clearController;
  late AnimationController _comboController;

  int _lastScore = 0;
  int _lastLinesCleared = 0;
  int _sessionXpAwarded = 0;
  DailyChallenge? _dailyChallenge;
  int? _activeMilestone;
  DopamineEvent? _activeDopamineEvent;
  bool _isLevelCompleteModalOpen = false;
  bool _scoreBadgePulse = false;

  int? _hoveredRow;
  int? _hoveredCol;
  BlockPiece? _hoveredPiece;
  bool _isValidHover = false;

  final GlobalKey _gridKey = GlobalKey();
  double _currentCellSize = 0.0;

  // Responsive ghost preview & line-clear projection
  Set<int> _projectedRows = const {};
  Set<int> _projectedCols = const {};
  Set<int> _projectedSquares = const {};

  // ── Intelligent Idle Hint System (Lightweight & Memory-Efficient) ───────
  Timer? _idleHintTimer;
  int? _idleHintPieceIndex;
  int? _idleHintRow;
  int? _idleHintCol;

  BlockPiece? get _idleHintPiece {
    if (_idleHintPieceIndex == null) return null;
    final state = ref.read(gameProvider);
    if (state == null) return null;
    if (_idleHintPieceIndex! >= state.availablePieces.length) return null;
    return state.availablePieces[_idleHintPieceIndex!];
  }

  bool _isCellIdleHint(int row, int col) {
    if (_idleHintRow == null || _idleHintCol == null || _idleHintPieceIndex == null) {
      return false;
    }
    final piece = _idleHintPiece;
    if (piece == null) return false;
    for (final cell in piece.occupiedCells) {
      if (_idleHintRow! + cell.x == row && _idleHintCol! + cell.y == col) {
        return true;
      }
    }
    return false;
  }

  void _onUserInteraction() {
    if (_idleHintPieceIndex != null || _idleHintRow != null) {
      setState(() {
        _idleHintPieceIndex = null;
        _idleHintRow = null;
        _idleHintCol = null;
      });
    }
    _resetIdleHintTimer();
  }

  void _clearIdleHint() {
    _idleHintTimer?.cancel();
    if (_idleHintPieceIndex != null || _idleHintRow != null) {
      setState(() {
        _idleHintPieceIndex = null;
        _idleHintRow = null;
        _idleHintCol = null;
      });
    }
  }

  void _resetIdleHintTimer() {
    _idleHintTimer?.cancel();
    if (!mounted) return;
    if (!ref.read(settingsProvider).hintsEnabled) return;
    final gameState = ref.read(gameProvider);
    if (gameState == null || gameState.isGameOver) return;

    _idleHintTimer = Timer(const Duration(seconds: 7), () {
      if (!mounted) return;
      _calculateAndShowIdleHint();
    });
  }

  void _calculateAndShowIdleHint() {
    if (!mounted) return;
    if (!ref.read(settingsProvider).hintsEnabled) return;
    final gameState = ref.read(gameProvider);
    if (gameState == null || gameState.isGameOver) return;
    if (_hoveredPiece != null || _activePowerUp != null) return;
    if (_gameOverShown || _isLevelCompleteModalOpen) return;

    final rows = widget.mode.gridRows;
    final cols = widget.mode.gridColumns;

    int? bestPieceIndex;
    int? bestRow;
    int? bestCol;
    int maxLines = 0;

    for (int i = 0; i < gameState.availablePieces.length; i++) {
      final piece = gameState.availablePieces[i];
      if (piece == null) continue;

      for (int r = 0; r <= rows - piece.height; r++) {
        for (int c = 0; c <= cols - piece.width; c++) {
          if (_canPlacePiece(piece, r, c, gameState)) {
            final clearingRows = <int>{};
            final clearingCols = <int>{};
            final clearingSquares = <int>{};
            _calculateProjectedClears(
              piece,
              r,
              c,
              gameState,
              clearingRows,
              clearingCols,
              clearingSquares,
            );
            final lines = clearingRows.length + clearingCols.length + clearingSquares.length;

            if (lines > maxLines) {
              maxLines = lines;
              bestPieceIndex = i;
              bestRow = r;
              bestCol = c;
              if (maxLines >= 2) break;
            } else if (bestPieceIndex == null) {
              bestPieceIndex = i;
              bestRow = r;
              bestCol = c;
            }
          }
        }
        if (maxLines >= 2) break;
      }
      if (maxLines >= 2) break;
    }

    if (bestPieceIndex != null && bestRow != null && bestCol != null && mounted) {
      setState(() {
        _idleHintPieceIndex = bestPieceIndex;
        _idleHintRow = bestRow;
        _idleHintCol = bestCol;
      });
    }
  }

  // Timed mode state (Speed Blast)
  Timer? _speedBlastTimer;
  int _speedBlastSeconds = 60;
  int? _bonusSecondsNotification;

  String get _effectiveSkin =>
      _trialThemeId ??
      widget.mode.defaultSkin ??
      ref.read(playerProvider).currentSkin;

  double get _dragLift => 48.0;

  void _updateThemeSoundPreset() {
    AudioService().setThemeSoundPreset(
      GameThemeConfig.forSkin(_effectiveSkin).soundPreset,
    );
  }

  // ── Floating Curiosity System (Interactive periodic surprises) ────────
  Timer? _curiositySpawnTimer;
  FloatingCuriosityItem? _activeCuriosityItem;
  double _curiosityYPercent = 0.45;
  bool _curiosityLeftToRight = true;
  Duration _curiosityDuration = const Duration(milliseconds: 3200);

  void _startCuriosityTimer() {
    _curiositySpawnTimer?.cancel();
    // Regular play periodic interval: 60 seconds
    _curiositySpawnTimer = Timer.periodic(const Duration(seconds: 60), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _triggerFloatingCuriosity();
    });
  }

  void _triggerFloatingCuriosity({
    FloatingCuriosityItem? overrideItem,
    Duration? overrideDuration,
    bool? overrideLeftToRight,
    double? overrideYPercent,
  }) {
    if (!mounted) return;
    // Don't spawn if modal / game over is active
    final gameState = ref.read(gameProvider);
    if (gameState == null ||
        gameState.isGameOver ||
        _gameOverShown ||
        _reviveModalActive ||
        _isLevelCompleteModalOpen) {
      return;
    }
    // Don't spawn if an item is already active on screen
    if (_activeCuriosityItem != null) return;

    final rng = math.Random();
    final item = overrideItem ?? FloatingCuriosityItem.generateRandom(rng);
    final duration = overrideDuration ??
        Duration(milliseconds: 2500 + rng.nextInt(1000));
    final leftToRight = overrideLeftToRight ?? rng.nextBool();
    final yPercent = overrideYPercent ?? (0.32 + rng.nextDouble() * 0.28);

    setState(() {
      _activeCuriosityItem = item;
      _curiosityLeftToRight = leftToRight;
      _curiosityYPercent = yPercent;
      _curiosityDuration = duration;
    });
  }

  @visibleForTesting
  void triggerCuriosityForTesting([
    FloatingCuriosityItem? item,
    Duration? duration,
    bool? leftToRight,
    double? yPercent,
  ]) {
    _triggerFloatingCuriosity(
      overrideItem: item,
      overrideDuration: duration,
      overrideLeftToRight: leftToRight,
      overrideYPercent: yPercent,
    );
  }

  @visibleForTesting
  FloatingCuriosityItem? get activeCuriosityItemForTesting =>
      _activeCuriosityItem;

  Future<void> _handleCuriosityTapped(FloatingCuriosityItem item) async {
    if (!mounted) return;
    EffectsService().heavyImpact();

    switch (item.type) {
      case FloatingCuriosityType.booster:
        final bKey = item.boosterKey ?? 'hammer';
        await StorageService().addPowerUp(bKey, 1);
        if (mounted) {
          setState(() {
            _powerUps = StorageService().getPowerUpInventory();
          });
          _showCuriosityBanner(
            icon: item.iconData,
            color: item.accentColor,
            title: 'BOOSTER UNLOCKED!',
            subtitle: '${item.label} added to your inventory in real time!',
          );
        }
        break;

      case FloatingCuriosityType.points:
        ref.read(gameProvider.notifier).addBonusScore(item.pointsAmount);
        await ref
            .read(playerProvider.notifier)
            .addXp((item.pointsAmount / 2).ceil());
        if (mounted) {
          setState(() {
            _scoreBadgePulse = true;
          });
          _showCuriosityBanner(
            icon: item.iconData,
            color: item.accentColor,
            title: 'LEVEL PROGRESS BOOST!',
            subtitle:
                '+${item.pointsAmount} Points added to level in real time!',
          );
        }
        break;

      case FloatingCuriosityType.coins:
        await ref.read(playerProvider.notifier).addCoins(item.coinsAmount);
        if (mounted) {
          _showCuriosityBanner(
            icon: item.iconData,
            color: item.accentColor,
            title: 'COINS COLLECTED!',
            subtitle:
                '+${item.coinsAmount} Coins added to balance in real time!',
          );
        }
        break;

      case FloatingCuriosityType.dollarCash:
        // $1.00 = 10 coins shop credit conversion
        await ref.read(playerProvider.notifier).addCoins(item.coinsAmount);
        if (mounted) {
          _showCuriosityBanner(
            icon: item.iconData,
            color: item.accentColor,
            title: '\$ CASH REWARD!',
            subtitle:
                '+\$1.00 Shop Credit (+${item.coinsAmount} Coins) added in real time!',
          );
        }
        break;

      case FloatingCuriosityType.bombHazard:
        EffectsService().vibrate();
        setState(() {
          _shakeTrigger++;
        });
        _showCuriosityBanner(
          icon: Icons.crisis_alert_rounded,
          color: const Color(0xFFEF4444),
          title: '💥 DETONATION HAZARD!',
          subtitle: 'Level resetting with a fresh board!',
        );
        await Future.delayed(const Duration(milliseconds: 450));
        if (mounted) {
          final currentLevel = ref.read(playerProvider).level;
          await _restartFromLevelBeginning(currentLevel);
        }
        break;

      case FloatingCuriosityType.interstitialAd:
        _clearIdleHint();
        bool adEarned = false;
        final isMobile =
            !kIsWeb && (Platform.isAndroid || Platform.isIOS);
        if (isMobile && !kDebugMode) {
          try {
            adEarned = await BlockStreakAdManager.instance
                .showRewardedInterstitialOnce();
          } catch (_) {}
        }

        final shouldReward = adEarned || !isMobile || kDebugMode;

        if (shouldReward) {
          await ref.read(playerProvider.notifier).addCoins(10);
          if (mounted) {
            _showCuriosityBanner(
              icon: Icons.monetization_on_rounded,
              color: const Color(0xFFFFD700),
              title: 'AD REWARD CLAIMED!',
              subtitle: 'You got 10 coins! Added in real time.',
            );
          }
        } else {
          if (mounted) {
            _showCuriosityBanner(
              icon: Icons.info_outline_rounded,
              color: Colors.white70,
              title: 'Ad Unavailable',
              subtitle: 'Could not load ad video right now.',
            );
          }
        }
        _resetIdleHintTimer();
        break;

      case FloatingCuriosityType.mysteryGift:
        await ref.read(playerProvider.notifier).addCoins(item.coinsAmount);
        ref.read(gameProvider.notifier).addBonusScore(item.pointsAmount);
        await ref.read(playerProvider.notifier).addXp(25);
        const bOptions = [
          'hammer',
          'bomb',
          'lightning',
          'shuffle',
          'clearRow',
          'clearCol'
        ];
        final bKey = bOptions[math.Random().nextInt(bOptions.length)];
        await StorageService().addPowerUp(bKey, 1);
        if (mounted) {
          setState(() {
            _powerUps = StorageService().getPowerUpInventory();
            _scoreBadgePulse = true;
          });
          _showCuriosityBanner(
            icon: item.iconData,
            color: item.accentColor,
            title: '🎁 MYSTERY GIFT OPENED!',
            subtitle:
                '+${item.coinsAmount} Coins, +${item.pointsAmount} PTS & 1 $bKey added!',
          );
        }
        break;

      case FloatingCuriosityType.feverMultiplier:
        ref.read(gameProvider.notifier).boostCombo(2);
        ref.read(gameProvider.notifier).addBonusScore(item.pointsAmount);
        if (mounted) {
          setState(() {
            _scoreBadgePulse = true;
          });
          _showCuriosityBanner(
            icon: item.iconData,
            color: item.accentColor,
            title: '🔥 COMBO SURGE ACTIVE!',
            subtitle:
                '+2x Multiplier boost & +${item.pointsAmount} Points added!',
          );
        }
        break;
    }
  }

  void _showCuriosityBanner({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        duration: const Duration(seconds: 3),
        content: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF13172C).withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.35),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: color,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  @override
  void initState() {
    super.initState();
    _sessionStartedAt = DateTime.now();
    _updateThemeSoundPreset();
    AudioService().playBackgroundMusic();
    _loadPowerUps();
    _placementController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      value: 1.0,
    );
    _clearController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _comboController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    if (widget.mode.timeLimit != null) {
      _speedBlastSeconds = widget.mode.timeLimit!;
      _startSpeedBlastTimer();
    }
    _resetIdleHintTimer();
    _startCuriosityTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_initializeScreenFlow());
    });
  }

  Future<void> _initializeScreenFlow() async {
    await _ensureModeSession();
    if (!mounted) return;
    await _showGameplayCoachMark();
    if (!mounted) return;
    await _offerLevelMilestones();
    if (!mounted) return;
    if (!widget.isResumed &&
        !widget.isDailyChallenge &&
        widget.mode.id != GameModes.tutorial.id) {
      final currentLevel = ref.read(playerProvider).level;
      await showLevelWelcome(
        context: context,
        level: currentLevel,
        accentColor: widget.mode.accentColor,
      );
    }
  }

  Future<void> _offerLevelMilestones() async {
    if (widget.isDailyChallenge ||
        widget.mode.id == GameModes.tutorial.id ||
        !mounted) {
      return;
    }

    final level = ref.read(playerProvider).level;
    if (level >= 3) await _showBombMilestone();
    if (level >= 5 && mounted) await _showZenWoodTrial();
  }

  Future<void> _showBombMilestone() async {
    final storage = StorageService();
    await storage.initialize();
    if (storage.getMilestoneLevels().contains(3) || !mounted) return;
    await storage.markMilestoneLevel(3);
    final added = await storage.addPowerUp('bomb', 1);
    if (!added) {
      throw StateError('Could not persist the level 3 Bomb Booster reward.');
    }
    if (!mounted) return;
    setState(() {
      _powerUps = storage.getPowerUpInventory();
      _bombDiscoveryActive = true;
    });

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Bomb Booster unlocked'),
        content: const Text('Tap to detonate 3x3 blast!'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }


  Future<void> _showZenWoodTrial() async {
    final storage = StorageService();
    await storage.initialize();
    if (storage.getMilestoneLevels().contains(5) || !mounted) return;
    await storage.markMilestoneLevel(5);
    if (!mounted) return;

    final tryTheme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('A little change of scenery'),
        content: const Text(
          'Theme Unlocked for 1 Match! Feel the new Zen Wood board',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Try Zen Wood'),
          ),
        ],
      ),
    );
    if (tryTheme == true && mounted) {
      setState(() => _trialThemeId = GameThemeConfig.zenWood.id);
      _updateThemeSoundPreset();
    }
  }

  Future<void> _showGameplayCoachMark() async {
    final modeId =
        'game-${widget.mode.id}${widget.isDailyChallenge ? '-daily' : ''}';
    await showGameplayCoachMark(
      context: context,
      modeId: modeId,
      modeName: widget.isDailyChallenge ? 'Daily Challenge' : widget.mode.name,
      hasBoosters: true,
    );
  }

  void _triggerScoreMilestone(int milestone) {
    if (!mounted) return;
    if (ref.read(settingsProvider).vibrationEnabled) {
      EffectsService().heavyImpact();
    }
    if (ref.read(settingsProvider).soundEnabled) {
      AudioService().playTriumphantFanfare();
    }

    setState(() {
      _activeMilestone = milestone;
      _scoreBadgePulse = true;
    });

    final config = ScoreMilestoneConfig.forMilestone(milestone);
    if (ref.read(settingsProvider).showParticles) {
      _particleController.emitAt(
        Offset(
          MediaQuery.sizeOf(context).width / 2,
          MediaQuery.sizeOf(context).height * 0.35,
        ),
        colors: config.gradientColors,
        count: 30,
      );
    }

    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _scoreBadgePulse = false);
    });
  }

  Future<void> _handleLevelCompletion(LevelResult levelResult) async {
    if (_isLevelCompleteModalOpen || !mounted) return;
    _isLevelCompleteModalOpen = true;

    // Pause Speed Blast timer if running
    _speedBlastTimer?.cancel();

    // Sound & Haptic
    if (ref.read(settingsProvider).vibrationEnabled) {
      EffectsService().heavyImpact();
    }
    if (ref.read(settingsProvider).soundEnabled) {
      AudioService().playTriumphantFanfare();
    }

    // Celebratory screen-wide particle blast
    if (ref.read(settingsProvider).showParticles) {
      _particleController.emitAt(
        Offset(
          MediaQuery.sizeOf(context).width / 2,
          MediaQuery.sizeOf(context).height * 0.32,
        ),
        colors: const [
          Color(0xFFFBBF24),
          Color(0xFF38BDF8),
          Color(0xFF34D399),
          Color(0xFFEC4899),
          Color(0xFFA855F7),
        ],
        count: 45,
      );
    }

    // Award real level completion rewards
    await ref.read(playerProvider.notifier).addCoins(50);
    final storage = StorageService();
    await storage.initialize();
    await storage.addPowerUp('shuffle', 1);
    if (mounted) {
      setState(() {
        _powerUps = storage.getPowerUpInventory();
      });
    }

    // Check newly unlocked game mode
    GameMode? newlyUnlockedMode;
    String? unlockedMode;
    if (levelResult.newLevel == 3) {
      newlyUnlockedMode = GameModes.woodoku;
      unlockedMode = 'Wood Block (9×9 + 3×3 Box Clears)';
    } else if (levelResult.newLevel == 6) {
      newlyUnlockedMode = GameModes.gravity;
      unlockedMode = 'Gravity Drop (Cascading Physics)';
    } else if (levelResult.newLevel == 10) {
      newlyUnlockedMode = GameModes.zen;
      unlockedMode = 'Zen Garden (No Timers + Rotation)';
    } else if (levelResult.newLevel == 15) {
      newlyUnlockedMode = GameModes.speed;
      unlockedMode = 'Speed Blast (60s Blitz Mode)';
    }

    final currentState = ref.read(gameProvider);

    if (!mounted) return;
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        return LevelCompletionDialog(
          completedLevel: levelResult.newLevel - 1,
          newLevel: levelResult.newLevel,
          score: currentState?.score ?? 0,
          linesCleared: currentState?.linesCleared ?? 0,
          maxCombo: currentState?.maxCombo ?? 0,
          rewardCoins: 50,
          rewardBoosterName: 'Shuffle Booster',
          unlockedModeName: unlockedMode,
          newlyUnlockedMode: newlyUnlockedMode,
          currentModeName: widget.mode.name,
          onContinue: () {
            Navigator.pop(dialogContext);
            _isLevelCompleteModalOpen = false;
            _transitionToNextLevel(levelResult.newLevel);
          },
          onRestartBeginning: () {
            Navigator.pop(dialogContext);
            _isLevelCompleteModalOpen = false;
            _restartFromLevelBeginning(levelResult.newLevel - 1);
          },
          onShiftToNewMode: (newMode) async {
            Navigator.pop(dialogContext);
            _isLevelCompleteModalOpen = false;
            await _shiftToNewMode(newMode);
          },
          onHome: () async {
            Navigator.pop(dialogContext);
            _isLevelCompleteModalOpen = false;
            await _finishSessionAndPopToHome();
          },
        );
      },
    );
  }

  /// Clears the grid for the new level, shows an animated welcome overlay,
  /// then resumes gameplay with a fresh board.
  Future<void> _transitionToNextLevel(int newLevel) async {
    if (!mounted) return;

    _curiositySpawnTimer?.cancel();
    if (_activeCuriosityItem != null) {
      setState(() => _activeCuriosityItem = null);
    }

    // 1. Clear the grid — fresh start for the new level
    ref.read(gameProvider.notifier).resetGridForNewLevel(
      playerLevel: newLevel,
    );

    // 2. Reset speed blast timer if applicable
    if (widget.mode.timeLimit != null) {
      _speedBlastSeconds = widget.mode.timeLimit!;
      _startSpeedBlastTimer();
    }

    // 3. Show the animated level welcome overlay
    await showLevelWelcome(
      context: context,
      level: newLevel,
      accentColor: widget.mode.accentColor,
    );

    // 4. Reset idle hint timer, restart curiosity timer, and refresh UI
    if (mounted) {
      _resetIdleHintTimer();
      _startCuriosityTimer();
      setState(() {});
    }
  }

  /// Clears the grid completely and restarts at the beginning of the level,
  /// showing the animated welcome overlay.
  Future<void> _restartFromLevelBeginning(int level) async {
    if (!mounted) return;

    _curiositySpawnTimer?.cancel();
    if (_activeCuriosityItem != null) {
      setState(() => _activeCuriosityItem = null);
    }

    // 1. Clear the grid completely — fresh restart at the beginning of the level
    ref.read(gameProvider.notifier).resetGridForNewLevel(
      playerLevel: level,
    );

    // 2. Reset speed blast timer if applicable
    if (widget.mode.timeLimit != null) {
      _speedBlastSeconds = widget.mode.timeLimit!;
      _startSpeedBlastTimer();
    }

    // 3. Show the animated level welcome overlay to engage and motivate
    await showLevelWelcome(
      context: context,
      level: level,
      accentColor: widget.mode.accentColor,
    );

    // 4. Reset idle hint timer, restart curiosity timer, and refresh UI
    if (mounted) {
      _resetIdleHintTimer();
      _startCuriosityTimer();
      setState(() {});
    }
  }

  Future<void> _shiftToNewMode(GameMode newMode) async {
    final gameState = ref.read(gameProvider);
    if (gameState != null && !widget.isDailyChallenge) {
      await ref.read(playerProvider.notifier).recordGame(
        modeId: widget.mode.id,
        score: gameState.score,
        linesCleared: gameState.linesCleared,
        blocksPlaced: gameState.blocksPlaced,
        maxCombo: gameState.maxCombo,
        xpEarned: 0,
      );
    }
    ref.read(gameProvider.notifier).endGameQuick();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(mode: newMode),
      ),
    );
  }

  Future<void> _finishSessionAndPopToHome() async {
    final gameState = ref.read(gameProvider);
    if (gameState != null && !widget.isDailyChallenge) {
      await ref.read(playerProvider.notifier).recordGame(
        modeId: widget.mode.id,
        score: gameState.score,
        linesCleared: gameState.linesCleared,
        blocksPlaced: gameState.blocksPlaced,
        maxCombo: gameState.maxCombo,
        xpEarned: 0,
      );
    }
    await _handleLeaveRequest();
  }

  void _startSpeedBlastTimer() {
    _speedBlastTimer?.cancel();
    _speedBlastTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final gameState = ref.read(gameProvider);
      if (gameState == null || gameState.isGameOver || _reviveModalActive) {
        return;
      }

      if (_speedBlastSeconds > 0) {
        setState(() => _speedBlastSeconds--);
        if (_speedBlastSeconds == 0) {
          timer.cancel();
          _handleSpeedTimeUp();
        }
      }
    });
  }

  void _handleSpeedTimeUp() {
    final gameNotifier = ref.read(gameProvider.notifier);
    final gameState = ref.read(gameProvider);
    if (gameState != null && !gameState.isGameOver) {
      gameNotifier.triggerGameOver();
      _showGameOverOverlay(ref.read(gameProvider) ?? gameState);
    }
  }

  void _addBonusTime(int seconds) {
    if (widget.mode.timeLimit == null) return;
    setState(() {
      _speedBlastSeconds += seconds;
      _bonusSecondsNotification = seconds;
    });
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _bonusSecondsNotification = null);
    });
  }

  /// Ensures [gameProvider] matches this screen's mode and session kind.
  Future<void> _ensureModeSession() async {
    if (!mounted) return;
    final state = ref.read(gameProvider);
    final kind = widget.isDailyChallenge
        ? GameSessionKind.dailyChallenge
        : GameSessionKind.career;
    var anchor = 0;
    if (widget.isDailyChallenge) {
      final challengeService = DailyChallengeService();
      await challengeService.initialize();
      if (!mounted) return;
      final challenge = challengeService.currentChallenge;
      if (challenge == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Today’s challenge is unavailable.')),
        );
        return;
      }
      _dailyChallenge = challenge;
      anchor = challenge.currentProgress;
    }
    if (state == null ||
        state.mode.id != widget.mode.id ||
        state.sessionKind != kind) {
      ref
          .read(gameProvider.notifier)
          .startGame(
            widget.mode,
            sessionKind: kind,
            challengeProgressAnchor: anchor,
            playerLevel: ref.read(playerProvider).level,
          );
    }
  }

  int get _sessionDurationSeconds => DateTime.now()
      .difference(_sessionStartedAt)
      .inSeconds
      .clamp(0, 24 * 60 * 60);

  Future<void> _finishSession({required bool completed}) async {
    final gameNotifier = ref.read(gameProvider.notifier);
    final gameState = ref.read(gameProvider);
    final result = await gameNotifier.endGame(
      completed: completed,
      gameDuration: _sessionDurationSeconds,
      usedUndo: (gameState?.undoCount ?? 0) > 0,
    );
    if (result.coinsAwarded > 0) {
      await ref.read(playerProvider.notifier).addCoins(result.coinsAwarded);
    }
  }

  bool _isExiting = false;
  bool _allowPop = false;

  Future<void> _syncChallengeProgress({required bool sessionFinished}) async {
    final gameState = ref.read(gameProvider);
    if (gameState == null || !gameState.isDailyChallenge) return;
    final challengeService = DailyChallengeService();
    await challengeService.initialize();
    final res = await challengeService.applySessionProgress(
      score: gameState.score,
      linesCleared: gameState.linesCleared,
      blocksPlaced: gameState.blocksPlaced,
      comboCount: gameState.maxCombo,
      gameDuration: _sessionDurationSeconds,
      usedUndo: gameState.undoCount > 0,
      usedBooster: gameState.boostersUsed > 0,
      xpEarned: _sessionXpAwarded,
      completed: gameState.isGameOver,
      mode: gameState.mode,
      progressAnchor: gameState.challengeProgressAnchor,
      sessionFinished: sessionFinished,
    );
    if (mounted) {
      setState(() {
        _dailyChallenge = res.challenge;
      });
    }
    if (res.justCompleted && res.coinsAwarded > 0) {
      await ref.read(playerProvider.notifier).addCoins(res.coinsAwarded);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '🎉 Daily Challenge Completed! +${res.coinsAwarded} Coins!',
            ),
            backgroundColor: const Color(0xFF14B8A6),
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  /// Persist or clear continue-save for AppBar / system back / Escape.
  Future<void> _handleLeaveRequest() async {
    if (_isExiting) return;
    _isExiting = true;
    try {
      final gameNotifier = ref.read(gameProvider.notifier);
      final gameState = ref.read(gameProvider);

      if (gameState != null && !gameState.isGameOver) {
        if (gameState.isDailyChallenge) {
          await _syncChallengeProgress(sessionFinished: false);
        }
        await gameNotifier.saveGame();
        gameNotifier.endGameQuick();
      } else if (gameState != null) {
        await _finishSession(completed: true);
      }

      if (!mounted) return;
      setState(() => _allowPop = true);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).pop();
      });
    } catch (_) {
      _isExiting = false;
      rethrow;
    }
  }

  @override
  void dispose() {
    // BGM continues across screen transitions — don't stop it here
    _idleHintTimer?.cancel();
    _curiositySpawnTimer?.cancel();
    _speedBlastTimer?.cancel();
    _placementController.dispose();
    _clearController.dispose();
    _comboController.dispose();
    super.dispose();
  }

  Future<void> _loadPowerUps() async {
    final storage = StorageService();
    await storage.initialize();
    if (!mounted) return;
    setState(() {
      _powerUps = storage.getPowerUpInventory();
      _powerUpsLoaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameProvider);
    final settings = ref.watch(settingsProvider);
    final player = ref.watch(playerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundId = player.currentBackground;
    final themeCanvas = GameThemeConfig.forSkin(
      _effectiveSkin,
    ).canvasForBrightness(isDark ? Brightness.dark : Brightness.light);

    ref.listen<bool>(hintsEnabledProvider, (prev, next) {
      if (!next) {
        _clearIdleHint();
      } else {
        _resetIdleHintTimer();
      }
    });

    // Handle game over or revive modal
    if ((gameState?.isGameOver ?? false) &&
        !_gameOverShown &&
        !_reviveModalActive &&
        !_isLevelCompleteModalOpen &&
        _powerUpsLoaded) {
      if ((gameState?.revivesUsed ?? 0) < 1 && !widget.isDailyChallenge) {
        _gameOverShown = true;
        _reviveModalActive = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showReviveCountdownDialog(gameState!);
        });
      } else {
        _gameOverShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showGameOverOverlay(gameState!);
        });
      }
    }

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _handleLeaveRequest();
      },
      child: Container(
        decoration: backgroundId == 'classic'
            ? BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: themeCanvas,
                ),
              )
            : AppBackgrounds.getDecoration(backgroundId, isDark),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (backgroundId != 'classic')
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: themeCanvas
                        .map((color) => color.withValues(alpha: 0.24))
                        .toList(growable: false),
                  ),
                ),
              ),
            Scaffold(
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
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                title: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.isDailyChallenge
                          ? 'Daily Challenge'
                          : widget.mode.name,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.isDailyChallenge)
                      Text(
                        widget.mode.name,
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                  ],
                ),
                actions: [
                  // Speed Blast Countdown Timer Badge
                  if (widget.mode.timeLimit != null)
                    _buildSpeedTimerBadge(isDark),
                  // Score display with 100-mark pulse animation
                  TweenAnimationBuilder<double>(
                    key: ValueKey(_scoreBadgePulse),
                    tween: Tween<double>(
                      begin: _scoreBadgePulse ? 1.25 : 1.0,
                      end: 1.0,
                    ),
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) {
                      return Transform.scale(
                        scale: scale,
                        child: child,
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 16),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            widget.mode.accentColor.withValues(alpha: 0.25),
                            widget.mode.accentColor.withValues(alpha: 0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: widget.mode.accentColor.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        '${gameState?.score ?? 0}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: widget.mode.accentColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              body: SafeArea(
                top: true,
                bottom: true,
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: (_) => _onUserInteraction(),
                  child: Stack(
                    children: [
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          children: [
                            // Top video-style banner ad
                            const TopMediaBannerAd(),

                            if (widget.isDailyChallenge)
                              _buildChallengeHud(isDark),

                            // Saga / Milestone Level Progress HUD
                            if (!widget.isDailyChallenge)
                              const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                child: LevelProgressHud(),
                              ),

                            if (_bombDiscoveryActive)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 2,
                                ),
                                child: Text(
                                  'Tap to detonate 3x3 blast!',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: GameThemeConfig.forSkin(
                                      _effectiveSkin,
                                    ).particlePalette.first,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),

                            // Weaponized Booster Bar
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              child: BoosterBar(
                                inventory: _powerUps,
                                activeBooster: _activePowerUp,
                                highlightedBooster: _bombDiscoveryActive
                                    ? 'bomb'
                                    : null,
                                onSelectBooster: (boosterId) {
                                  setState(() {
                                    _activePowerUp = boosterId.isEmpty
                                        ? null
                                        : boosterId;
                                    if (boosterId == 'bomb') {
                                      _bombDiscoveryActive = false;
                                    }
                                  });
                                },
                                onShuffle: () async {
                                  if ((_powerUps['shuffle'] ?? 0) <= 0) return;
                                  await ref
                                      .read(gameProvider.notifier)
                                      .useShuffle();
                                  await _consumePowerUp('shuffle');
                                },
                                isDark: isDark,
                              ),
                            ),

                            // Game grid (zoom enhanced with ScreenShakeWrapper)
                            Expanded(
                              flex: 7,
                              child: Center(
                                child: ScreenShakeWrapper(
                                  trigger: _shakeTrigger,
                                  child: _buildGameGrid(
                                    gameState,
                                    settings,
                                    isDark,
                                  ),
                                ),
                              ),
                            ),

                            // Available pieces (anti-overflow with adaptive sizing)
                            Flexible(
                              flex: 2,
                              child: _buildPieceSelector(
                                gameState,
                                settings,
                                isDark,
                              ),
                            ),
                          ],
                        ),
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

                    // 100-mark celebratory milestone banner overlay
                    if (_activeMilestone != null)
                      ScoreMilestoneBanner(
                        milestone: _activeMilestone!,
                        onDismissed: () {
                          if (mounted) {
                            setState(() => _activeMilestone = null);
                          }
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          // Floating Curiosity Item (Interactive surprise traversing across screen)
          if (_activeCuriosityItem != null)
            FloatingCuriosityWidget(
              key: ValueKey(_activeCuriosityItem!.id),
              item: _activeCuriosityItem!,
              isDark: isDark,
              startYPercent: _curiosityYPercent,
              leftToRight: _curiosityLeftToRight,
              duration: _curiosityDuration,
              onTapped: (item) => _handleCuriosityTapped(item),
              onDismissed: () {
                if (mounted) {
                  setState(() => _activeCuriosityItem = null);
                }
              },
            ),
        ],
      ),
      ),
    );
  }


  Widget _buildGameGrid(
    GameState? gameState,
    AppSettings settings,
    bool isDark,
  ) {
    if (gameState == null) return const SizedBox.shrink();

    final cols = widget.mode.gridColumns;
    final rows = widget.mode.gridRows;

    return LayoutBuilder(
      builder: (context, constraints) {
        final screen = MediaQuery.sizeOf(context);
        final rawW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : screen.width;
        final rawH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : screen.height * 0.55;
        // Tight padding (10dp) so the grid zooms to maximum responsive width
        final maxWidth = (rawW - 10).clamp(1.0, double.infinity);
        final maxHeight = (rawH - 10).clamp(1.0, double.infinity);

        final boardTheme = GameThemeConfig.forSkin(
          _effectiveSkin,
        ).boardForBrightness(isDark ? Brightness.dark : Brightness.light);
        final borderWidth = _activePowerUp != null
            ? 3.0
            : (isDark ? 1.0 : boardTheme.bevel);
        const pad = 2.0;
        final chrome = (borderWidth + pad) * 2;

        final innerMaxW = (maxWidth - chrome).clamp(1.0, double.infinity);
        final innerMaxH = (maxHeight - chrome).clamp(1.0, double.infinity);

        final cellSize = math.min(innerMaxW / cols, innerMaxH / rows) - 0.001;
        if (!cellSize.isFinite || cellSize <= 0) {
          return const SizedBox.shrink();
        }

        final gridWidth = cols * cellSize;
        final gridHeight = rows * cellSize;
        _currentCellSize = cellSize;

        return AnimatedBuilder(
          animation: _placementController,
          child: FittedBox(
            fit: BoxFit.contain,
            child: GestureDetector(
              onTapUp: _activePowerUp != null
                  ? (details) => _handlePowerUpTap(details, cellSize)
                  : null,
              child: Container(
                key: _gridKey,
                width: gridWidth + chrome,
                height: gridHeight + chrome,
                padding: const EdgeInsets.all(pad),
                clipBehavior: Clip.hardEdge,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [boardTheme.surface, boardTheme.edge],
                    stops: const [0.0, 1.0],
                  ),
                  borderRadius: BorderRadius.circular(boardTheme.radius),
                  boxShadow: [
                    if (isDark)
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.6),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      )
                    else ...[
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.8),
                        blurRadius: 10,
                        offset: const Offset(-4, -4),
                      ),
                    ],
                  ],
                  border: Border.all(
                    color: _activePowerUp != null
                        ? Colors.orangeAccent
                        : boardTheme.edge,
                    width: borderWidth,
                  ),
                ),
                child: RepaintBoundary(
                  child: SizedBox(
                    width: gridWidth,
                    height: gridHeight,
                    child: Column(
                      children: [
                        for (int row = 0; row < rows; row++)
                          Expanded(
                            child: Row(
                              children: [
                                for (int col = 0; col < cols; col++)
                                  Expanded(
                                    child: _buildGridCell(
                                      row,
                                      col,
                                      gameState,
                                      settings,
                                      isDark,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          builder: (context, child) {
            final progress = 1 - _placementController.value;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.diagonal3Values(
                1.0 + 0.06 * progress,
                1.0 - 0.06 * progress,
                1.0,
              ),
              child: child,
            );
          },
        );
      },
    );
  }


  Widget _buildGridCell(
    int row,
    int col,
    GameState gameState,
    AppSettings settings,
    bool isDark,
  ) {
    final cellValue = gameState.grid[row][col];
    final isHovered =
        _hoveredRow != null &&
        _hoveredCol != null &&
        _hoveredPiece != null &&
        _isCellHovered(row, col);

    final isClearing =
        gameState.clearingRows.contains(row) ||
        gameState.clearingCols.contains(col);

    if (cellValue == ThematicGridMatrix.voidCell) {
      return const SizedBox.shrink();
    }

    final int sq = widget.mode.squareSize ?? 3;
    final int boxRow = row ~/ sq;
    final int boxCol = col ~/ sq;
    final int boxIndex = boxRow * (widget.mode.gridColumns ~/ sq) + boxCol;
    final bool isAlternatingSquare =
        widget.mode.clearSquares && ((boxRow + boxCol) % 2 == 1);
    final bool isRightSectorEdge =
        widget.mode.clearSquares &&
        (col % sq == sq - 1) &&
        (col < widget.mode.gridColumns - 1);
    final bool isBottomSectorEdge =
        widget.mode.clearSquares &&
        (row % sq == sq - 1) &&
        (row < widget.mode.gridRows - 1);

    final cellMargin = EdgeInsets.only(
      left: 1.5,
      top: 1.5,
      right: isRightSectorEdge ? 3.5 : 1.5,
      bottom: isBottomSectorEdge ? 3.5 : 1.5,
    );

    if (cellValue == ThematicGridMatrix.obstacleCell) {
      return Container(
        margin: cellMargin,
        child: ThematicObstacleCell(isDark: isDark, isClearing: isClearing),
      );
    }

    final bool isProjectedClear =
        _isValidHover &&
        (_projectedRows.contains(row) ||
            _projectedCols.contains(col) ||
            _projectedSquares.contains(boxIndex));

    // Case 1: Cell already occupied by a placed block
    if (cellValue != null) {
      final isCollision = isHovered && !_isValidHover;
      return Container(
        margin: cellMargin,
        child: Stack(
          children: [
            Block3DCell(
              colorIndex: cellValue,
              colorblind: settings.colorblindHighContrast,
              isClearing: isClearing,
              margin: 0,
              skinId: _effectiveSkin,
            ),
            // Projected line clear shimmer aura
            if (isProjectedClear)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Colors.white, width: 2.0),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.7),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
              ),
            // Collision warning overlay when user hovers a shape on top of an occupied cell
            if (isCollision)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: Colors.redAccent, width: 1.5),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // Case 2: Empty cell, valid shape placement preview (Responsive Ghost Hint)
    if (isHovered && _isValidHover) {
      return Container(
        margin: cellMargin,
        child: Stack(
          children: [
            Opacity(
              opacity: 0.72,
              child: Block3DCell(
                colorIndex: _hoveredPiece!.colorIndex,
                colorblind: settings.colorblindHighContrast,
                margin: 0,
                skinId: _effectiveSkin,
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(
                    color: isProjectedClear
                        ? Colors.white
                        : Colors.cyanAccent.withValues(alpha: 0.85),
                    width: isProjectedClear ? 2.0 : 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isProjectedClear
                          ? Colors.cyanAccent.withValues(alpha: 0.8)
                          : Colors.blueAccent.withValues(alpha: 0.45),
                      blurRadius: isProjectedClear ? 8 : 4,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Case 3: Empty cell, but hovered piece placement is invalid (collision elsewhere)
    if (isHovered && !_isValidHover) {
      return Container(
        margin: cellMargin,
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: Colors.redAccent.withValues(alpha: 0.6),
            width: 1.2,
          ),
        ),
      );
    }

    // Case 4: Empty cell that is part of a projected line/square clear
    if (isProjectedClear) {
      return Container(
        margin: cellMargin,
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF1B2333)
              : const Color(0xFFE2E8F0).withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: Colors.cyanAccent.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.25),
              blurRadius: 4,
            ),
          ],
        ),
      );
    }

    // Case 5: Idle Hint cell (Proactive suggestion when player is idle)
    final bool isIdleHint = _isCellIdleHint(row, col) &&
        settings.hintsEnabled &&
        _hoveredPiece == null;

    if (isIdleHint && _idleHintPiece != null) {
      return Container(
        margin: cellMargin,
        child: Stack(
          children: [
            Opacity(
              opacity: 0.42,
              child: Block3DCell(
                colorIndex: _idleHintPiece!.colorIndex,
                colorblind: settings.colorblindHighContrast,
                margin: 0,
                skinId: _effectiveSkin,
              ),
            ),
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: const Color(0xFFFFD166),
                    width: 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFFD166).withValues(alpha: 0.45),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.lightbulb_outline_rounded,
                    color: Color(0xFFFFD166),
                    size: 13,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Case 6: Default empty cell
    final boardTheme = GameThemeConfig.forSkin(
      _effectiveSkin,
    ).boardForBrightness(isDark ? Brightness.dark : Brightness.light);
    final emptyCellColor = isAlternatingSquare
        ? Color.lerp(boardTheme.slot, boardTheme.edge, 0.16)!
        : boardTheme.slot.withValues(alpha: isDark ? 0.82 : 0.76);

    return Container(
      margin: cellMargin,
      decoration: BoxDecoration(
        color: emptyCellColor,
        borderRadius: BorderRadius.circular(boardTheme.radius * 0.3),
        border: Border.all(
          color: boardTheme.slotBorder.withValues(alpha: 0.52),
        ),
      ),
    );
  }


  bool _isCellHovered(int row, int col) {
    if (_hoveredRow == null || _hoveredCol == null || _hoveredPiece == null) {
      return false;
    }
    for (final cell in _hoveredPiece!.occupiedCells) {
      if (_hoveredRow! + cell.x == row && _hoveredCol! + cell.y == col) {
        return true;
      }
    }
    return false;
  }

  void _calculateProjectedClears(
    BlockPiece piece,
    int targetRow,
    int targetCol,
    GameState gameState,
    Set<int> outRows,
    Set<int> outCols,
    Set<int> outSquares,
  ) {
    final mode = widget.mode;
    final rows = mode.gridRows;
    final cols = mode.gridColumns;

    final pieceCells = <int>{};
    for (final cell in piece.occupiedCells) {
      final r = targetRow + cell.x;
      final c = targetCol + cell.y;
      if (r >= 0 && r < rows && c >= 0 && c < cols) {
        pieceCells.add(r * cols + c);
      }
    }

    // Check rows
    if (mode.clearRows) {
      for (int r = 0; r < rows; r++) {
        bool full = true;
        for (int c = 0; c < cols; c++) {
          final isFilled =
              gameState.grid[r][c] != null || pieceCells.contains(r * cols + c);
          if (!isFilled) {
            full = false;
            break;
          }
        }
        if (full) outRows.add(r);
      }
    }

    // Check columns
    if (mode.clearColumns) {
      for (int c = 0; c < cols; c++) {
        bool full = true;
        for (int r = 0; r < rows; r++) {
          final isFilled =
              gameState.grid[r][c] != null || pieceCells.contains(r * cols + c);
          if (!isFilled) {
            full = false;
            break;
          }
        }
        if (full) outCols.add(c);
      }
    }

    // Check 3x3 squares (Woodoku mode)
    if (mode.clearSquares && mode.squareSize != null) {
      final sq = mode.squareSize!;
      final numBoxRows = rows ~/ sq;
      final numBoxCols = cols ~/ sq;
      for (int boxRow = 0; boxRow < numBoxRows; boxRow++) {
        for (int boxCol = 0; boxCol < numBoxCols; boxCol++) {
          bool full = true;
          for (int r = boxRow * sq; r < boxRow * sq + sq; r++) {
            for (int c = boxCol * sq; c < boxCol * sq + sq; c++) {
              final isFilled =
                  gameState.grid[r][c] != null ||
                  pieceCells.contains(r * cols + c);
              if (!isFilled) {
                full = false;
                break;
              }
            }
            if (!full) break;
          }
          if (full) {
            outSquares.add(boxRow * numBoxCols + boxCol);
          }
        }
      }
    }
  }

  void _updateHoverFromTouch(
    Offset globalPos,
    BlockPiece piece,
    GameState gameState,
  ) {
    final box = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || _currentCellSize <= 0) return;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderWidth = _activePowerUp != null ? 3.0 : (isDark ? 1.0 : 2.0);
    const pad = 2.0;
    final inset = borderWidth + pad;

    final touchPoint = globalPos + Offset(0, -_dragLift);
    final localPoint = box.globalToLocal(touchPoint);

    final double boardX = localPoint.dx - inset;
    final double boardY = localPoint.dy - inset;

    final cols = widget.mode.gridColumns;
    final rows = widget.mode.gridRows;

    // Buffer around grid before cancelling hint
    final buffer = _currentCellSize * 1.5;
    if (boardX < -buffer ||
        boardX > (cols * _currentCellSize) + buffer ||
        boardY < -buffer ||
        boardY > (rows * _currentCellSize) + buffer) {
      if (_hoveredRow != null || _hoveredCol != null) {
        setState(() {
          _hoveredRow = null;
          _hoveredCol = null;
          _hoveredPiece = null;
          _isValidHover = false;
          _projectedRows = const {};
          _projectedCols = const {};
          _projectedSquares = const {};
        });
      }
      return;
    }

    // Responsively center the shape under user's finger and snap to grid
    final int col = ((boardX / _currentCellSize) - (piece.width / 2.0))
        .round()
        .clamp(0, cols - piece.width);
    final int row = ((boardY / _currentCellSize) - (piece.height / 2.0))
        .round()
        .clamp(0, rows - piece.height);

    final isValid = _canPlacePiece(piece, row, col, gameState);

    final newProjectedRows = <int>{};
    final newProjectedCols = <int>{};
    final newProjectedSquares = <int>{};

    if (isValid) {
      _calculateProjectedClears(
        piece,
        row,
        col,
        gameState,
        newProjectedRows,
        newProjectedCols,
        newProjectedSquares,
      );
    }

    if (_hoveredRow != row ||
        _hoveredCol != col ||
        _isValidHover != isValid ||
        _hoveredPiece != piece ||
        _projectedRows.length != newProjectedRows.length ||
        _projectedCols.length != newProjectedCols.length ||
        _projectedSquares.length != newProjectedSquares.length) {
      setState(() {
        _hoveredRow = row;
        _hoveredCol = col;
        _hoveredPiece = piece;
        _isValidHover = isValid;
        _projectedRows = newProjectedRows;
        _projectedCols = newProjectedCols;
        _projectedSquares = newProjectedSquares;
      });

      if (isValid && ref.read(settingsProvider).vibrationEnabled) {
        EffectsService().lightImpact();
      }
    }
  }

  Widget _buildPieceSelector(
    GameState? gameState,
    AppSettings settings,
    bool isDark,
  ) {
    if (gameState == null) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableW = constraints.maxWidth;
        final availableH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 120.0;

        // Padding consumed: top 4 + bottom 8 = 12
        const vertPad = 12.0;
        final rotateH = widget.mode.rotatePieces ? 32.0 : 0.0;

        // Slot must fit inside available height minus padding & rotate btn.
        // No minimum clamp — allow pieces to shrink on compact screens.
        final maxSlotH = (availableH - rotateH - vertPad).clamp(0.0, 110.0);
        final maxSlotW = ((availableW - 44.0) / 3).clamp(0.0, 110.0);
        final slot = math.min(maxSlotW, maxSlotH);

        if (slot <= 0) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(3, (index) {
              final piece = gameState.availablePieces[index];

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
                height: slot + rotateH,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: InstantDraggable<BlockPiece>(
                        data: piece,
                        dragAnchorStrategy: pointerDragAnchorStrategy,
                        onDragStarted: () {
                          setState(() {
                            _draggedPieceIndex = index;
                          });
                          EffectsService().selectionClick();
                          ref.read(gameProvider.notifier).startDrag(index);
                        },
                        onDragUpdate: (details) {
                          _updateHoverFromTouch(
                            details.globalPosition,
                            piece,
                            gameState,
                          );
                        },
                        onDragEnd: (details) async {
                          await _handleDropFromTouch(gameState, piece);
                        },
                        feedback: Transform.translate(
                          offset: Offset(0, -_dragLift),
                          child: FractionalTranslation(
                            translation: const Offset(-0.5, -0.5),
                            child: _buildDragFeedbackPiece(
                              piece,
                              settings.colorblindHighContrast,
                              slot,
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
                        child: _buildPieceWidget(
                          piece,
                          1.0,
                          settings.colorblindHighContrast,
                          slot,
                        ),
                      ),
                    ),
                    if (widget.mode.rotatePieces)
                      GestureDetector(
                        onTap: () {
                          if (settings.vibrationEnabled) {
                            EffectsService().mediumImpact();
                          }
                          ref.read(gameProvider.notifier).rotatePiece(index);
                        },
                        child: Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: widget.mode.accentColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.rotate_right,
                            size: 18,
                            color: widget.mode.accentColor,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ),
        );
      },
    );
  }


  Widget _buildDragFeedbackPiece(
    BlockPiece piece,
    bool colorblind,
    double baseSlot,
  ) {
    // When dragged over grid, match grid cell size so the ghost hint is 1:1 directly underneath
    final cellSize = _currentCellSize > 0
        ? _currentCellSize
        : (baseSlot * 1.15) / 5;

    return Material(
      color: Colors.transparent,
      child: Transform.scale(
        scale: 1.08,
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
                                elevated: true,
                                skinId: _effectiveSkin,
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


  Widget _buildPieceWidget(
    BlockPiece piece,
    double scale,
    bool colorblind,
    double baseSlot,
  ) {
    final maxSize = baseSlot * scale;
    // Allow padding so bevels and borders don't clip
    final innerBox = (maxSize - 6.0).clamp(20.0, double.infinity);
    // Use maximum of piece dimensions, at least 3 so smaller pieces stay proportional
    final maxDim = math.max(math.max(piece.width, piece.height), 3);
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
                                skinId: _effectiveSkin,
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


  Future<void> _handleDropFromTouch(
    GameState gameState,
    BlockPiece piece,
  ) async {
    final targetRow = _hoveredRow;
    final targetCol = _hoveredCol;
    final isValid = _isValidHover;
    final cachedIndex = _draggedPieceIndex;

    setState(() {
      _hoveredRow = null;
      _hoveredCol = null;
      _hoveredPiece = null;
      _isValidHover = false;
      _draggedPieceIndex = null;
      _projectedRows = const {};
      _projectedCols = const {};
      _projectedSquares = const {};
    });

    ref.read(gameProvider.notifier).endDrag();

    if (targetRow != null &&
        targetCol != null &&
        isValid &&
        cachedIndex != null) {
      if (_canPlacePiece(piece, targetRow, targetCol, gameState)) {
        await _placePiece(piece, targetRow, targetCol, cachedIndex);
      }
    }
  }

  bool _canPlacePiece(BlockPiece piece, int row, int col, GameState gameState) {
    for (final cell in piece.occupiedCells) {
      final gridR = row + cell.x;
      final gridC = col + cell.y;

      if (gridR < 0 ||
          gridR >= widget.mode.gridRows ||
          gridC < 0 ||
          gridC >= widget.mode.gridColumns) {
        return false;
      }
      if (gameState.grid[gridR][gridC] != null) return false;
    }
    return true;
  }

  Future<void> _placePiece(
    BlockPiece piece,
    int row,
    int col,
    int pieceIndex,
  ) async {
    final gameNotifier = ref.read(gameProvider.notifier);

    _lastScore = ref.read(gameProvider)?.score ?? 0;
    _lastLinesCleared = ref.read(gameProvider)?.linesCleared ?? 0;
    await gameNotifier.placePiece(pieceIndex, row, col);

    if (ref.read(settingsProvider).vibrationEnabled) {
      EffectsService().mediumImpact();
    }

    if (ref.read(settingsProvider).showAnimations) {
      _placementController.forward(from: 0.0);
    }

    final newState = ref.read(gameProvider);
    if (newState != null) {
      final gained = newState.score - _lastScore;

      // ── Real-time XP award for live progress bar updates ──
      final linesGained = newState.linesCleared - _lastLinesCleared;
      if (linesGained > 0 && widget.mode.timeLimit != null) {
        _addBonusTime(linesGained * 5); // +5s per cleared line
      }
      final xpDelta = (gained > 0 ? gained ~/ 10 : 0) + (linesGained * 5);
      if (xpDelta > 0) {
        _sessionXpAwarded += xpDelta;
        final levelResult =
            await ref.read(playerProvider.notifier).addXp(xpDelta);
        if (levelResult.didLevelUp) {
          await _handleLevelCompletion(levelResult);
        } else {
          await _offerLevelMilestones();
        }
      }
      if (newState.isDailyChallenge) {
        await _syncChallengeProgress(sessionFinished: false);
      }

      // ── Check 100-mark milestone achievement with dynamic tier animations ──
      final oldHundreds = _lastScore ~/ 100;
      final newHundreds = newState.score ~/ 100;
      if (newHundreds > oldHundreds && newHundreds >= 1) {
        final milestone = newHundreds * 100;
        _triggerScoreMilestone(milestone);
      }

      // ── Instant Dopamine Feedback (Placements, Multi-Line Clears & Combos) ──
      final totalLines =
          newState.clearingRows.length + newState.clearingCols.length;
      final isSquareClear =
          widget.mode.clearSquares && gained >= 15 && linesGained == 0;

      if (gained > 0 || totalLines > 0 || newState.combo > 1) {
        final dopamineEvent = DopamineEvent.forMove(
          linesCleared: totalLines > 0 ? totalLines : linesGained,
          scoreDelta: gained,
          combo: newState.combo,
          isSquareClear: isSquareClear,
          modeColor: widget.mode.accentColor,
        );

        setState(() {
          _activeDopamineEvent = dopamineEvent;
        });

        // Trigger dynamic particle pop corresponding to dopamine colors
        if (ref.read(settingsProvider).showParticles &&
            (totalLines > 0 || newState.combo > 1)) {
          final renderBox =
              _gridKey.currentContext?.findRenderObject() as RenderBox?;
          if (renderBox != null) {
            final center = renderBox.localToGlobal(
              Offset(renderBox.size.width / 2, renderBox.size.height / 2),
            );
            _particleController.emitAt(
              center,
              colors: dopamineEvent.gradientColors,
              count: totalLines >= 3 ? 35 : (totalLines >= 2 ? 24 : 16),
            );
          }
        }
      }

      // Check for combo
      if (newState.combo > 1) {
        if (ref.read(settingsProvider).showAnimations) {
          _comboController.forward(from: 0.0);
        }
      }

      // Line clear feedback & screen shake
      if (totalLines > 0) {
        if (ref.read(settingsProvider).vibrationEnabled) {
          EffectsService().heavyImpact();
        }
        if (ref.read(settingsProvider).showAnimations) {
          _clearController.forward(from: 0.0);
        }
        // Micro screen shake for 2+ simultaneous line clears
        if (totalLines >= 2 && ref.read(settingsProvider).showAnimations) {
          setState(() => _shakeTrigger++);
        }
      }
    }
  }

  void _handlePowerUpTap(TapUpDetails details, double cellSize) async {
    if (_activePowerUp == null) return;

    final gameState = ref.read(gameProvider);
    if (gameState == null) return;

    final localPosition = details.localPosition;
    final col = (localPosition.dx / cellSize).floor();
    final row = (localPosition.dy / cellSize).floor();

    if (row < 0 ||
        row >= widget.mode.gridRows ||
        col < 0 ||
        col >= widget.mode.gridColumns) {
      return;
    }

    final gameNotifier = ref.read(gameProvider.notifier);

    switch (_activePowerUp) {
      case 'bomb':
        await gameNotifier.useBomb3x3(row, col);
        await _consumePowerUp('bomb');
        if (ref.read(settingsProvider).showAnimations) {
          setState(() => _shakeTrigger++);
        }
        if (ref.read(settingsProvider).showParticles) {
          _particleController.emitAt(
            details.globalPosition,
            color: const Color(0xFFFF5722),
            count: 24,
          );
        }
        break;
      case 'lightning':
        await gameNotifier.useLightningLaser(row, col);
        await _consumePowerUp('lightning');
        if (ref.read(settingsProvider).showAnimations) {
          setState(() => _shakeTrigger++);
        }
        if (ref.read(settingsProvider).showParticles) {
          _particleController.emitAt(
            details.globalPosition,
            color: const Color(0xFF00E5FF),
            count: 24,
          );
        }
        break;
      case 'hammer':
        if (gameState.grid[row][col] != null &&
            gameState.grid[row][col] != ThematicGridMatrix.voidCell) {
          await gameNotifier.useHammer(row, col);
          await _consumePowerUp('hammer');
          if (ref.read(settingsProvider).showParticles) {
            _particleController.emitAt(
              details.globalPosition,
              color: const Color(0xFF10B981),
              count: 16,
            );
          }
        }
        break;
      case 'clearRow':
        await gameNotifier.useClearRow(row);
        await _consumePowerUp('clearRow');
        if (ref.read(settingsProvider).showAnimations) {
          setState(() => _shakeTrigger++);
        }
        break;
      case 'clearCol':
        await gameNotifier.useClearColumn(col);
        await _consumePowerUp('clearCol');
        if (ref.read(settingsProvider).showAnimations) {
          setState(() => _shakeTrigger++);
        }
        break;
      case 'shuffle':
        await gameNotifier.useShuffle();
        await _consumePowerUp('shuffle');
        break;
    }

    setState(() {
      _activePowerUp = null;
    });
  }

  Future<void> _consumePowerUp(String type) async {
    final storage = StorageService();
    await storage.consumePowerUp(type);
    setState(() {
      _powerUps[type] = (_powerUps[type] ?? 0) - 1;
    });
  }

  // === 5-Second Rewarded Revive Countdown Dialog ===
  void _showReviveCountdownDialog(GameState gameState) {
    int remainingSeconds = 5;
    Timer? countdownTimer;
    bool isReviving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            countdownTimer ??= Timer.periodic(const Duration(seconds: 1), (
              timer,
            ) {
              if (remainingSeconds <= 1) {
                timer.cancel();
                if (Navigator.of(dialogContext).canPop()) {
                  Navigator.of(dialogContext).pop();
                }
                _reviveModalActive = false;
                _showGameOverOverlay(gameState);
              } else {
                setDialogState(() {
                  remainingSeconds--;
                });
              }
            });

            final progress = remainingSeconds / 5.0;

            return SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: EdgeInsets.fromLTRB(
                    24,
                    0,
                    24,
                    16 + MediaQuery.paddingOf(context).bottom,
                  ),
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E2235), Color(0xFF0F121C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: const Color(0xFFFF9800).withValues(alpha: 0.6),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFF9800).withValues(alpha: 0.3),
                        blurRadius: 30,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Countdown Dial
                        SizedBox(
                          width: 84,
                          height: 84,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircularProgressIndicator(
                                value: progress,
                                strokeWidth: 6,
                                backgroundColor: Colors.white12,
                                valueColor: const AlwaysStoppedAnimation(
                                  Color(0xFFFF9800),
                                ),
                              ),
                              Text(
                                '$remainingSeconds',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Out of Moves!',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Watch Ad to Revive & Clear 4x4 Grid!\nRedeal 3 playable pieces and earn +100 points.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.8),
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Watch Ad Revive Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: isReviving
                                ? null
                                : () async {
                                    final scaffoldMessenger =
                                        ScaffoldMessenger.of(context);
                                    countdownTimer?.cancel();
                                    setDialogState(() => isReviving = true);

                                    final rewarded = await BlockStreakAdManager
                                        .instance
                                        .showReviveRewardedAd();
                                    if (!mounted) return;

                                    if (rewarded) {
                                      final revived = await ref
                                          .read(gameProvider.notifier)
                                          .reviveGame();
                                      if (!mounted) return;
                                      if (dialogContext.mounted &&
                                          Navigator.of(
                                            dialogContext,
                                          ).canPop()) {
                                        Navigator.of(dialogContext).pop();
                                      }
                                      _reviveModalActive = false;
                                      _gameOverShown = false;
                                      if (revived && mounted) {
                                        AudioService().playBackgroundMusic();
                                        scaffoldMessenger.showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              '🎉 REVIVED! Center cleared +100 bonus points!',
                                            ),
                                            backgroundColor: Colors.green,
                                            duration: Duration(seconds: 2),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      }
                                    } else {
                                      if (dialogContext.mounted &&
                                          Navigator.of(
                                            dialogContext,
                                          ).canPop()) {
                                        Navigator.of(dialogContext).pop();
                                      }
                                      _reviveModalActive = false;
                                      _showGameOverOverlay(gameState);
                                    }
                                  },
                            icon: const Icon(
                              Icons.play_circle_fill_rounded,
                              size: 24,
                            ),
                            label: Text(
                              isReviving
                                  ? 'Loading Ad...'
                                  : 'REVIVE & CONTINUE',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFF9800),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 6,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Skip / Give Up
                        TextButton(
                          onPressed: () {
                            countdownTimer?.cancel();
                            if (Navigator.of(dialogContext).canPop()) {
                              Navigator.of(dialogContext).pop();
                            }
                            _reviveModalActive = false;
                            _showGameOverOverlay(gameState);
                          },
                          child: Text(
                            'No thanks, end game',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.5),
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }


  // === Premium Game Over Overlay ===
  void _showGameOverOverlay(GameState gameState) {
    AudioService().stopBackgroundMusic();
    final trialTheme = _trialThemeId;
    if (trialTheme != null && mounted) {
      setState(() => _trialThemeId = null);
      _updateThemeSoundPreset();
    }
    unawaited(BlockStreakAdManager.instance.onGameCompleted());
    final playerNotifier = ref.read(playerProvider.notifier);
    final xpEarned = _sessionXpAwarded;
    final highScore =
        ref.read(playerProvider).modeHighScores[widget.mode.id] ?? 0;
    final isNewHighScore = gameState.score > highScore;

    final isBoardEmpty = gameState.grid.every(
      (row) => row.every(
        (cell) => cell == null || cell == ThematicGridMatrix.voidCell,
      ),
    );

    // XP already awarded in real-time during gameplay; pass 0 to avoid double-counting
    playerNotifier.recordGame(
      modeId: widget.mode.id,
      score: gameState.score,
      linesCleared: gameState.linesCleared,
      blocksPlaced: gameState.blocksPlaced,
      xpEarned: 0,
      maxCombo: gameState.maxCombo,
      perfectClear: isBoardEmpty,
    );

    if (ref.read(settingsProvider).vibrationEnabled) {
      EffectsService().heavyImpact();
    }

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      transitionDuration: const Duration(milliseconds: 400),
      transitionBuilder: (context, anim, secondaryAnim, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.3),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutBack)),
          child: FadeTransition(opacity: anim, child: child),
        );
      },
      pageBuilder: (dialogContext, anim, secondaryAnim) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Center(
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: widget.mode.accentColor.withValues(alpha: 0.3),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          widget.mode.accentColor.withValues(alpha: 0.3),
                          widget.mode.accentColor.withValues(alpha: 0.1),
                        ],
                      ),
                    ),
                    child: Icon(
                      isNewHighScore ? Icons.emoji_events : Icons.sports_score,
                      size: 56,
                      color: isNewHighScore
                          ? Colors.amber
                          : widget.mode.accentColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isNewHighScore ? '🎉 New High Score!' : 'Game Over',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: isDark ? Colors.white : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          widget.mode.accentColor.withValues(alpha: 0.2),
                          widget.mode.accentColor.withValues(alpha: 0.05),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${gameState.score}',
                          style: TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.w900,
                            color: widget.mode.accentColor,
                            height: 1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'POINTS',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: widget.mode.accentColor.withValues(
                              alpha: 0.7,
                            ),
                            letterSpacing: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatChip(
                        Icons.clear_all,
                        '${gameState.linesCleared}',
                        'Lines',
                        isDark,
                      ),
                      _buildStatChip(
                        Icons.extension,
                        '${gameState.blocksPlaced}',
                        'Blocks',
                        isDark,
                      ),
                      _buildStatChip(
                        Icons.auto_awesome,
                        '+$xpEarned',
                        'XP',
                        isDark,
                      ),
                    ],
                  ),
                  if (!_doubleCoinsClaimed) ...[
                    const SizedBox(height: 18),
                    StatefulBuilder(
                      builder: (buttonContext, setRewardState) => SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _doubleCoinsInProgress
                              ? null
                              : () async {
                                  if (_doubleCoinsClaimed ||
                                      _doubleCoinsInProgress) {
                                    return;
                                  }
                                  setRewardState(
                                    () => _doubleCoinsInProgress = true,
                                  );
                                  final reward = await BlockStreakAdManager
                                      .instance
                                      .showRewardedCoinsFlow(
                                        context: buttonContext,
                                        rewardOverride: 120,
                                        title: 'Double your coins',
                                        subtitle:
                                            'Watch an optional video to earn +120 coins.',
                                        primaryLabel: 'Watch Ad',
                                        onGrantCoins: (coins) => ref
                                            .read(playerProvider.notifier)
                                            .addCoins(coins),
                                      );
                                  if (!mounted || !buttonContext.mounted) {
                                    return;
                                  }
                                  setRewardState(() {
                                    _doubleCoinsInProgress = false;
                                    _doubleCoinsClaimed = reward != null;
                                  });
                                },
                          icon: const Icon(Icons.play_circle_outline),
                          label: Text(
                            _doubleCoinsInProgress
                                ? 'Loading Ad...'
                                : 'Watch Ad to Double Coins (+120 Coins!)',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF658B72),
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (trialTheme != null) ...[
                    const SizedBox(height: 18),
                    _buildThemeTrialShowcaseCard(
                      trialTheme,
                      dialogContext,
                      isDark,
                    ),
                  ],
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.of(dialogContext).pop();
                            final gameNotifier = ref.read(
                              gameProvider.notifier,
                            );
                            await gameNotifier.clearSavedGame();
                            await _finishSession(completed: true);
                            if (!mounted) return;
                            await BlockStreakAdManager.instance
                                .maybeShowPostGameRewardedInterstitial(
                                  context,
                                  grantCoins: (n) => ref
                                      .read(playerProvider.notifier)
                                      .addCoins(n),
                                );
                            if (mounted) Navigator.of(context).pop();
                          },
                          icon: const Icon(Icons.home),
                          label: const Text('Home'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: isDark
                                ? Colors.white70
                                : AppColors.textSecondaryLight,
                            side: BorderSide(
                              color: isDark
                                  ? Colors.white24
                                  : Colors.grey.shade300,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            Navigator.of(dialogContext).pop();
                            await _finishSession(completed: true);
                            if (!mounted) return;
                            AudioService().playBackgroundMusic();
                            _gameOverShown = false;
                            _doubleCoinsClaimed = false;
                            _doubleCoinsInProgress = false;
                            _sessionXpAwarded = 0;
                            _lastLinesCleared = 0;
                            _sessionStartedAt = DateTime.now();
                            final currentLevel = ref.read(playerProvider).level;
                            ref
                                .read(gameProvider.notifier)
                                .startGame(
                                  widget.mode,
                                  playerLevel: currentLevel,
                                );
                            // Show animated level welcome before playing again
                            await showLevelWelcome(
                              context: context,
                              level: currentLevel,
                              accentColor: widget.mode.accentColor,
                            );
                            if (mounted) {
                              _resetIdleHintTimer();
                              setState(() {});
                            }
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text('Play Again'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.mode.accentColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 4,
                            shadowColor: widget.mode.accentColor.withValues(
                              alpha: 0.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ShareScoreButton(
                    score: gameState.score,
                    modeName: widget.mode.name,
                    playerLevel: ref.read(playerProvider).level,
                    highScore: isNewHighScore ? gameState.score : highScore,
                    accentColor: widget.mode.accentColor,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }


  Widget _buildThemeTrialShowcaseCard(
    String themeId,
    BuildContext dialogContext,
    bool isDark,
  ) {
    final theme = GameThemeConfig.forSkin(themeId);
    final accent = theme.blockPalette.first;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Liked ${theme.name}? Visit the Shop to make it yours!',
            style: TextStyle(
              color: isDark ? Colors.white : AppColors.textPrimaryLight,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ShopScreen()),
                );
              },
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Visit Shop'),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildStatChip(
    IconData icon,
    String value,
    String label,
    bool isDark,
  ) {
    return Column(
      children: [
        Icon(icon, color: widget.mode.accentColor, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : AppColors.textPrimaryLight,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: isDark
                ? AppColors.textTertiaryDark
                : AppColors.textTertiaryLight,
          ),
        ),
      ],
    );
  }


  Widget _buildSpeedTimerBadge(bool isDark) {
    final isUrgent = _speedBlastSeconds <= 10;
    final mins = _speedBlastSeconds ~/ 60;
    final secs = _speedBlastSeconds % 60;
    final timeStr = '$mins:${secs.toString().padLeft(2, '0')}';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_bonusSecondsNotification != null)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Text(
              '+${_bonusSecondsNotification}s',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: Color(0xFF10B981),
              ),
            ),
          ),
        Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: isUrgent
                ? const Color(0xFFEF4444).withValues(alpha: 0.2)
                : const Color(0xFFFF9800).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isUrgent
                  ? const Color(0xFFEF4444)
                  : const Color(0xFFFF9800),
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.timer_rounded,
                size: 15,
                color: isUrgent
                    ? const Color(0xFFEF4444)
                    : const Color(0xFFFF9800),
              ),
              const SizedBox(width: 4),
              Text(
                timeStr,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: isUrgent
                      ? const Color(0xFFEF4444)
                      : const Color(0xFFFF9800),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }


  Widget _buildChallengeHud(bool isDark) {
    final challenge =
        _dailyChallenge ?? DailyChallengeService().currentChallenge;
    if (challenge == null) return const SizedBox.shrink();
    final progress = challenge.progressPercent;
    final isCompleted = challenge.isCompleted;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.cardDark.withValues(alpha: 0.8)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.dividerDark : AppColors.dividerLight,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCompleted ? Icons.check_circle : Icons.military_tech,
                color: isCompleted ? Colors.teal : Colors.amber,
                size: 19,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  challenge.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                challenge.rewardClaimed
                    ? 'REWARD CLAIMED'
                    : '+${challenge.rewardCoins} COINS',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: challenge.rewardClaimed
                      ? Colors.teal
                      : Colors.amber.shade700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  challenge.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white70 : Colors.black54,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                challenge.progressText,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: isDark ? Colors.white12 : Colors.black12,
              valueColor: AlwaysStoppedAnimation<Color>(
                isCompleted ? Colors.teal : widget.mode.accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }


}
