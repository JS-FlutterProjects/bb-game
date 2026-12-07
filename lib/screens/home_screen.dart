import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_review/in_app_review.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../utils/app_theme.dart';
import '../utils/game_theme_config.dart';
import '../utils/slide_route.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'achievements_screen.dart';
import 'shop_screen.dart';
import 'tutorial_screen.dart';
import 'visual_level_map_screen.dart';
import 'auth_screen.dart';
import 'saga_map_screen.dart';
import 'bot_battle_screen.dart';
import '../widgets/streak_calendar.dart';
import '../widgets/game_mode_carousel.dart';
import 'leaderboard_screen.dart';
import 'two_player_game_screen.dart';
import 'stats_screen.dart';
import 'game_tour_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _hasSavedGame = false;
  bool _hasSavedDailyChallenge = false;
  bool _isContinueDismissed = false;
  bool _isStartingDailyChallenge = false;
  DailyChallenge? _dailyChallenge;
  late DateTime _sessionStart;

  @override
  void initState() {
    super.initState();
    _sessionStart = DateTime.now();
    _checkSavedGame();
    _initializeDailyChallenge();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_runFirstLaunchFlow());
    });
  }

  @override
  void dispose() {
    final secs = DateTime.now().difference(_sessionStart).inSeconds;
    unawaited(StorageService().appendSessionSeconds(secs));
    super.dispose();
  }

  Future<void> _bootstrapRetention() async {
    final storage = StorageService();
    await storage.initialize();
    if (!mounted) return;

    final today = AdEconomy.dayKey(DateTime.now());
    final lastBonusDay = storage.getDailyLoginBonusDay();

    if (lastBonusDay == null) {
      // First time opening the game after install: silently set the day key
      // so the popup is skipped today but will appear on subsequent days.
      await storage.setDailyLoginBonusDay(today);
    } else if (lastBonusDay != today && mounted) {
      final player = ref.read(playerProvider);
      final bonus = (25 + player.currentStreak * 5).clamp(25, 200);
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Daily welcome back'),
          content: Text(
            'Day streak: ${player.currentStreak}\n'
            'Claim $bonus bonus coins for coming back today.',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await storage.setDailyLoginBonusDay(today);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Maybe later'),
            ),
            FilledButton(
              onPressed: () async {
                await ref.read(playerProvider.notifier).addCoins(bonus);
                await storage.setDailyLoginBonusDay(today);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Claim'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _runFirstLaunchFlow() async {
    await _checkLoginStreak();
    if (!mounted) return;
    await _bootstrapRetention();
    if (!mounted) return;
    await _checkFirstTimeUser();
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (mounted) await _showGameTourIfNeeded();
    if (mounted) await _showWeeklyReviewPromptIfNeeded();
  }

  Future<void> _showWeeklyReviewPromptIfNeeded() async {
    final storage = StorageService();
    final reviewPrompt = ReviewPromptService();
    try {
      final player = storage.loadPlayerProfile();
      final shouldPrompt = await reviewPrompt.shouldPrompt(
        gamesPlayed: player?.gamesPlayed ?? 0,
      );
      if (!mounted || !shouldPrompt) return;

      await reviewPrompt.markPrompted();
      if (!mounted) return;
      final action = await showDialog<_ReviewPromptAction>(
        context: context,
        builder: (context) => const _ReviewPromptDialog(),
      );

      if (!mounted || action == null) return;
      if (action == _ReviewPromptAction.alreadyReviewed) {
        await reviewPrompt.markReviewed();
        return;
      }
      if (action == _ReviewPromptAction.writeReview) {
        try {
          if (defaultTargetPlatform == TargetPlatform.android) {
            await InAppReview.instance.openStoreListing();
          } else {
            await InAppReview.instance.requestReview();
          }
        } catch (error, stackTrace) {
          debugPrint(
            'Could not open the store review flow: $error\n$stackTrace',
          );
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('The store review flow could not be opened.'),
              ),
            );
          }
        }
      }
    } catch (error, stackTrace) {
      debugPrint(
        'Could not check the review invitation schedule: $error\n$stackTrace',
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not load the review reminder.')),
        );
      }
    }
  }

  Future<void> _showGameTourIfNeeded() async {
    final storage = StorageService();
    await storage.initialize();
    final playerProfile = storage.loadPlayerProfile();
    final isNewPlayer = playerProfile == null || playerProfile.gamesPlayed == 0;
    final tourPending = storage.isGameTourPending();
    if (!mounted ||
        (!isNewPlayer && !tourPending) ||
        storage.hasCompletedGameTour()) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameTourScreen(onStartClassic: _startNewGame),
      ),
    );
  }

  Future<void> _initializeDailyChallenge() async {
    final challengeService = DailyChallengeService();
    await challengeService.initialize();
    if (!mounted) return;
    final hasSavedChallenge = await ref
        .read(gameProvider.notifier)
        .hasChallengeGame();
    if (!mounted) return;
    setState(() {
      _dailyChallenge = challengeService.currentChallenge;
      _hasSavedDailyChallenge = hasSavedChallenge;
    });
  }

  Future<void> _checkFirstTimeUser() async {
    final storage = StorageService();
    await storage.initialize();

    // Check if tutorial has been completed
    final tutorialCompleted = storage.isTutorialCompleted();
    final playerProfile = storage.loadPlayerProfile();

    // Show tutorial if:
    // 1. Tutorial not completed AND
    // 2. No existing player profile (truly first time) OR games played is 0
    final isFirstTime =
        !tutorialCompleted &&
        (playerProfile == null || playerProfile.gamesPlayed == 0);

    if (isFirstTime && mounted) {
      final savedPending = await storage.setGameTourPending(true);
      if (!savedPending && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your game tour.')),
        );
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const TutorialScreen()),
      );
    }
  }

  Future<void> _checkLoginStreak() async {
    final playerNotifier = ref.read(playerProvider.notifier);
    await playerNotifier.initialized;
    await playerNotifier.updateLoginStreak();
  }

  Future<void> _checkSavedGame() async {
    final gameNotifier = ref.read(gameProvider.notifier);
    final hasSaved = await gameNotifier.hasSavedGame();
    if (!mounted) return;
    setState(() {
      _hasSavedGame = hasSaved;
      // After a session, surface Continue again when a save exists (new or updated).
      if (hasSaved) {
        _isContinueDismissed = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    final xpProgress = ref.watch(playerXpProvider);
    final isTwoPlayer = ref.watch(isTwoPlayerProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasColors = GameThemeConfig.forSkin(
      player.currentSkin,
    ).canvasForBrightness(isDark ? Brightness.dark : Brightness.light);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: canvasColors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight;
              final w = constraints.maxWidth;
              final s = (w / 375.0).clamp(0.85, 1.25);
              final isCompact = h < 720;

              final contentList = [
                // Top Bar: Burger Menu, Streak, Coins (interactive)
                _buildTopBar(player, isDark, s),

                // Centered 3D Game Logo
                _buildLogo(h),

                // Level & XP Bar + Daily Gift
                _buildLevelXpBar(player, xpProgress, isDark),

                // 2-Player Mode Active Banner (if enabled)
                if (isTwoPlayer) _buildTwoPlayerBanner(isDark),

                // Daily Challenge Card (sleek horizontal gamified quest)
                _buildDailyChallengeCard(isDark),

                // Continue Game Banner (if saved session exists)
                if (_hasSavedGame && !_isContinueDismissed)
                  _buildContinueBanner(isDark),
              ];

              return SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        ...contentList,
                        const Spacer(),
                        // Main Game Modes: Centered with equal margin from top and bottom widgets
                        _buildGameModesCarousel(h, isDark, player),
                        const Spacer(),
                        const SizedBox(height: 4),
                        _buildBottomNav(isDark, isCompact: isCompact),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  BoxDecoration _tactileCapsule({
    required bool isDark,
    required List<Color> lightGradient,
    required List<Color> darkGradient,
    required Color lightBevel,
    required Color darkBevel,
    BorderRadius? borderRadius,
    double bevelHeight = 2.5,
    List<BoxShadow>? extraShadows,
    Color? lightRim,
    Color? darkRim,
  }) {
    final radius = borderRadius ?? BorderRadius.circular(13);
    final rimColor = isDark
        ? (darkRim ?? Colors.white.withValues(alpha: 0.15))
        : (lightRim ?? Colors.white.withValues(alpha: 0.8));
    final bevelColor = isDark ? darkBevel : lightBevel;

    return BoxDecoration(
      gradient: LinearGradient(
        colors: isDark ? darkGradient : lightGradient,
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ),
      borderRadius: radius,
      border: Border.all(color: rimColor, width: 1.0),
      boxShadow: [
        BoxShadow(
          color: bevelColor,
          offset: Offset(0, bevelHeight),
          blurRadius: 0,
        ),
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
          blurRadius: 8,
          offset: Offset(0, bevelHeight + 2),
        ),
        ...?extraShadows,
      ],
    );
  }

  Widget _buildTopBar(PlayerProfile player, bool isDark, double s) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: (18.0 * s).clamp(14.0, 24.0),
        vertical: 4.0,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Burger Menu (Settings) & Cloud Sync
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
                child: Container(
                  padding: EdgeInsets.all((8.0 * s).clamp(6.0, 10.0)),
                  decoration: _tactileCapsule(
                    isDark: isDark,
                    borderRadius: BorderRadius.circular(13),
                    lightGradient: const [Colors.white, Color(0xFFF1F5F9)],
                    darkGradient: const [Color(0xFF262C4E), Color(0xFF181C33)],
                    lightBevel: const Color(0xFFCBD5E1),
                    darkBevel: const Color(0xFF0F1222),
                    bevelHeight: 2.5,
                  ),
                  child: Image.asset(
                    'assets/icon/menu_icon.png',
                    width: 20 * s,
                    height: 20 * s,
                  ),
                ),
              ),
              SizedBox(width: (8.0 * s).clamp(6.0, 10.0)),
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  );
                },
                child: Container(
                  padding: EdgeInsets.all((8.0 * s).clamp(6.0, 10.0)),
                  decoration: _tactileCapsule(
                    isDark: isDark,
                    borderRadius: BorderRadius.circular(13),
                    lightGradient: const [Colors.white, Color(0xFFF1F5F9)],
                    darkGradient: const [Color(0xFF262C4E), Color(0xFF181C33)],
                    lightBevel: const Color(0xFFCBD5E1),
                    darkBevel: const Color(0xFF0F1222),
                    bevelHeight: 2.5,
                    extraShadows: [
                      BoxShadow(
                        color: (isDark
                                ? const Color(0xFF00E5FF)
                                : const Color(0xFF0284C7))
                            .withValues(alpha: 0.22),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.cloud_sync_rounded,
                    color: isDark
                        ? const Color(0xFF00E5FF)
                        : const Color(0xFF0284C7),
                    size: 20 * s,
                  ),
                ),
              ),
            ],
          ),

          // Streak & Coins (Arcade 3D capsules)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Streak Pill
              GestureDetector(
                onTap: () => StreakCalendarModal.show(context),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (10.0 * s).clamp(8.0, 14.0),
                    vertical: (6.0 * s).clamp(4.0, 7.0),
                  ),
                  decoration: _tactileCapsule(
                    isDark: isDark,
                    borderRadius: BorderRadius.circular(22),
                    lightGradient: const [Colors.white, Color(0xFFFFF7ED)],
                    darkGradient: const [Color(0xFF2E243A), Color(0xFF1E1729)],
                    lightBevel: const Color(0xFFFED7AA),
                    darkBevel: const Color(0xFF3B1818),
                    lightRim: const Color(0xFFFFEDD5),
                    darkRim: const Color(0xFFFF7043).withValues(alpha: 0.38),
                    bevelHeight: 2.5,
                    extraShadows: [
                      BoxShadow(
                        color: const Color(0xFFFF5722).withValues(
                          alpha: isDark ? 0.25 : 0.12,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/icon/flame_icon.png',
                        width: 18.0 * s,
                        height: 18.0 * s,
                      ),
                      SizedBox(width: 4.0 * s),
                      Text(
                        '${player.currentStreak}',
                        style: TextStyle(
                          fontSize: (15.0 * s).clamp(13.0, 18.0),
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: (8.0 * s).clamp(6.0, 12.0)),
              // Coins Pill (tappable -> opens Shop)
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    SlideFromRightRoute(page: const ShopScreen()),
                  );
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: (10.0 * s).clamp(8.0, 14.0),
                    vertical: (6.0 * s).clamp(4.0, 7.0),
                  ),
                  decoration: _tactileCapsule(
                    isDark: isDark,
                    borderRadius: BorderRadius.circular(22),
                    lightGradient: const [Colors.white, Color(0xFFFEFCE8)],
                    darkGradient: const [Color(0xFF2E2A40), Color(0xFF1C1929)],
                    lightBevel: const Color(0xFFFEF08A),
                    darkBevel: const Color(0xFF382909),
                    lightRim: const Color(0xFFFEF9C3),
                    darkRim: const Color(0xFFFFC107).withValues(alpha: 0.38),
                    bevelHeight: 2.5,
                    extraShadows: [
                      BoxShadow(
                        color: const Color(0xFFFFB300).withValues(
                          alpha: isDark ? 0.25 : 0.12,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Image.asset(
                        'assets/icon/coin_icon.png',
                        width: 18.0 * s,
                        height: 18.0 * s,
                      ),
                      SizedBox(width: 6.0 * s),
                      Text(
                        '${player.coins}',
                        style: TextStyle(
                          fontSize: (15.0 * s).clamp(13.0, 18.0),
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      SizedBox(width: 6.0 * s),
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF22C55E), Color(0xFF15803D)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF86EFAC),
                            width: 0.8,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xFF14532D),
                              offset: Offset(0, 1.5),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Image.asset(
                          'assets/icon/plus_icon.png',
                          width: (10.0 * s).clamp(9.0, 13.0),
                          height: (10.0 * s).clamp(9.0, 13.0),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogo(double screenHeight) {
    final logoH = (screenHeight * 0.08).clamp(44.0, 66.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Center(
        child: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: (isDark
                        ? const Color(0xFF6366F1)
                        : const Color(0xFF818CF8))
                    .withValues(alpha: isDark ? 0.22 : 0.12),
                blurRadius: 26,
                spreadRadius: 3,
              ),
            ],
          ),
          child: Image.asset(
            'assets/icon/hs_top_icon.png',
            height: logoH,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }

  Widget _buildLevelXpBar(
    PlayerProfile player,
    (int, int, double) xpProgress,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 3.0),
      child: Row(
        children: [
          // Level & XP Bar (Interactive -> opens StatsScreen)
          Expanded(
            child: GestureDetector(
              onTap: () {
                Navigator.push(
                  context,
                  SlideFromRightRoute(page: const StatsScreen()),
                );
              },
              child: Row(
                children: [
                  // 3D Gamer Level Shield Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF3B82F6),
                          Color(0xFF2563EB),
                          Color(0xFF1D4ED8),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF93C5FD).withValues(alpha: 0.7),
                        width: 1.0,
                      ),
                      boxShadow: [
                        const BoxShadow(
                          color: Color(0xFF172554),
                          offset: Offset(0, 3.0),
                          blurRadius: 0,
                        ),
                        BoxShadow(
                          color: const Color(0xFF1D4ED8).withValues(alpha: 0.45),
                          offset: const Offset(0, 4),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/icon/level_icon.png',
                          width: 16,
                          height: 16,
                        ),
                        const SizedBox(width: 5),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'LEVEL',
                              style: TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFDBEAFE),
                                letterSpacing: 0.6,
                              ),
                            ),
                            Text(
                              '${player.level}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.0,
                                shadows: [
                                  Shadow(
                                    color: Colors.black45,
                                    blurRadius: 2,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Inset 3D XP Progress Bar
                  Expanded(
                    child: Container(
                      height: 28,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF12162B)
                            : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? Colors.black87
                              : const Color(0xFFCBD5E1),
                          width: 1.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.35 : 0.06,
                            ),
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return TweenAnimationBuilder<double>(
                                  key: ValueKey(player.level),
                                  tween: Tween<double>(
                                    begin: 0.0,
                                    end: xpProgress.$3.clamp(0.0, 1.0),
                                  ),
                                  duration: const Duration(milliseconds: 600),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, animatedProgress, _) {
                                    return Container(
                                      width:
                                          constraints.maxWidth *
                                          animatedProgress,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFFE082),
                                            Color(0xFFFFB300),
                                            Color(0xFFF59E0B),
                                            Color(0xFFD97706),
                                          ],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.7,
                                          ),
                                          width: 0.8,
                                        ),
                                        boxShadow: [
                                          const BoxShadow(
                                            color: Color(0xFFB45309),
                                            offset: Offset(0, 1.8),
                                            blurRadius: 0,
                                          ),
                                          BoxShadow(
                                            color: const Color(0xFFF59E0B)
                                                .withValues(alpha: 0.45),
                                            blurRadius: 6,
                                            offset: const Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                          Center(
                            child: Text(
                              '${xpProgress.$1} / ${xpProgress.$2} XP',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                                shadows: [
                                  Shadow(
                                    color: isDark
                                        ? Colors.black87
                                        : Colors.white.withValues(alpha: 0.8),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // 3D Tactile Daily Gift Button
          GestureDetector(
            onTap: () => _showDailyGiftDialog(isDark),
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF2C2448), Color(0xFF1B1630)]
                      : const [Colors.white, Color(0xFFFAF5FF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFD8B4FE).withValues(alpha: 0.6)
                      : Colors.white,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? const Color(0xFF150F26)
                        : const Color(0xFFE9D5FF),
                    offset: const Offset(0, 2.8),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: const Color(0xFFA855F7).withValues(
                      alpha: isDark ? 0.35 : 0.2,
                    ),
                    offset: const Offset(0, 3),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Image.asset(
                'assets/icon/gift_icon.png',
                width: 22,
                height: 22,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDailyGiftDialog(bool isDark) async {
    final storage = StorageService();
    final today = AdEconomy.dayKey(DateTime.now());
    if (storage.getDailyGiftClaimDay() == today) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Already claimed today! Come back tomorrow.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E223D) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/icon/reward_card.png', width: 110, height: 110),
            const SizedBox(height: 14),
            Text(
              'DAILY REWARD',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Claim your daily coin gift!',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white70 : Colors.black54,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                ref.read(playerProvider.notifier).addCoins(10);
                await storage.setDailyGiftClaimDay(today);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('+10 coins claimed!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Claim',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  const SizedBox(width: 8),
                  Image.asset(
                    'assets/icon/coins_icon.png',
                    width: 18,
                    height: 18,
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    '10',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTwoPlayerBanner(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 3.0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [
                  Color(0xFF7C3AED),
                  Color(0xFF6D28D9),
                  Color(0xFF4C1D95),
                ]
              : const [
                  Color(0xFFF3E8FF),
                  Color(0xFFE9D5FF),
                  Color(0xFFDDD6FE),
                ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? const Color(0xFFA78BFA).withValues(alpha: 0.6)
              : Colors.white,
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0xFF2E1065) : const Color(0xFFC084FC),
            offset: const Offset(0, 2.8),
            blurRadius: 0,
          ),
          BoxShadow(
            color: const Color(0xFF6B21A8).withValues(
              alpha: isDark ? 0.35 : 0.12,
            ),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            Icons.people_alt_rounded,
            color: Color(0xFFA855F7),
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '2-Player Pass & Play Active',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: isDark ? Colors.white : const Color(0xFF581C87),
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              ref
                  .read(settingsProvider.notifier)
                  .setPlayerMode(PlayerMode.singlePlayer);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDark
                      ? const [Color(0xFF3B0764), Color(0xFF2E1065)]
                      : const [Colors.white, Color(0xFFF8FAFC)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFFA78BFA).withValues(alpha: 0.4)
                      : Colors.white,
                  width: 1.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark
                        ? const Color(0xFF1E053A)
                        : const Color(0xFFCBD5E1),
                    offset: const Offset(0, 2.0),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                'Solo Mode',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF581C87),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyChallengeCard(bool isDark) {
    final challenge = _dailyChallenge;
    if (challenge == null) return const SizedBox();

    final isCompleted = challenge.isCompleted;
    final progressPercent = challenge.progressPercent;
    final rewardCoins = challenge.rewardCoins; // Strictly 5 coins

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 4.0),
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isCompleted
              ? const [
                  Color(0xFF14B8A6),
                  Color(0xFF0D9488),
                  Color(0xFF0F766E),
                  Color(0xFF115E59),
                ]
              : const [
                  Color(0xFFFF2E93),
                  Color(0xFFD81B60),
                  Color(0xFF9C0B57),
                  Color(0xFF880E4F),
                ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isCompleted
              ? const Color(0xFF99F6E4).withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isCompleted
                ? const Color(0xFF042F2E)
                : const Color(0xFF4A0023),
            offset: const Offset(0, 3.5),
            blurRadius: 0,
          ),
          BoxShadow(
            color: (isCompleted
                    ? const Color(0xFF0F766E)
                    : const Color(0xFF880E4F))
                .withValues(alpha: 0.45),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Mission Icon + Title + 3D Reward Badge (+5 Coins)
          Row(
            children: [
              Image.asset(
                'assets/icon/mission_icon.png',
                width: 18,
                height: 18,
              ),
              const SizedBox(width: 8),
              const Text(
                'DAILY CHALLENGE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.6,
                  shadows: [
                    Shadow(
                      color: Colors.black38,
                      blurRadius: 2,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // 3D Reward Badge (+5 Coins)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0x3D000000), Color(0x66000000)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: const Color(0xFFFFE082),
                    width: 0.8,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xFFB45309),
                      offset: Offset(0, 1.5),
                      blurRadius: 0,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      challenge.rewardClaimed
                          ? Icons.check_circle
                          : Icons.monetization_on,
                      size: 13,
                      color: const Color(0xFFFFD700),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      challenge.rewardClaimed ? 'CLAIMED' : '+$rewardCoins',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFFFD700),
                        shadows: [
                          Shadow(
                            color: Colors.black45,
                            blurRadius: 2,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // Bottom Row: Task description + Progress bar on Left, 3D Action button on Right
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Left: Description & Inset 3D Progress Bar
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      challenge.description,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Colors.black38,
                            blurRadius: 2,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 5),
                    // Inset 3D Progress Row
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: Colors.black54,
                                width: 0.8,
                              ),
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    width:
                                        constraints.maxWidth * progressPercent,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: isCompleted
                                            ? const [
                                                Color(0xFF5EEAD4),
                                                Color(0xFF14B8A6),
                                              ]
                                            : const [
                                                Color(0xFFFF80AB),
                                                Color(0xFFFF4081),
                                              ],
                                      ),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.7,
                                        ),
                                        width: 0.6,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color:
                                              (isCompleted
                                                      ? Colors.tealAccent
                                                      : const Color(0xFFFF4081))
                                                  .withValues(alpha: 0.8),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          challenge.progressText,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            shadows: [
                              Shadow(
                                color: Colors.black45,
                                blurRadius: 2,
                                offset: Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Right: 3D Tactile Action Pill Button
              GestureDetector(
                key: const ValueKey('daily-challenge-action'),
                onTap: isCompleted ? null : _startDailyChallenge,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isCompleted
                          ? const [
                              Color(0xFF2DD4BF),
                              Color(0xFF14B8A6),
                              Color(0xFF0F766E),
                            ]
                          : const [
                              Colors.white,
                              Color(0xFFF8FAFC),
                              Color(0xFFF1F5F9),
                            ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isCompleted
                          ? const Color(0xFF99F6E4)
                          : Colors.white,
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isCompleted
                            ? const Color(0xFF0F766E)
                            : const Color(0xFFCBD5E1),
                        offset: const Offset(0, 2.5),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        offset: const Offset(0, 3),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isCompleted
                            ? 'Done ✓'
                            : _hasSavedDailyChallenge
                            ? 'Continue'
                            : 'Play',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.3,
                          color: isCompleted
                              ? Colors.white
                              : const Color(0xFFC00C78),
                        ),
                      ),
                      if (!isCompleted) ...[
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 11,
                          color: Color(0xFFC00C78),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContinueBanner(bool isDark) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 3.0),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF3B82F6),
            Color(0xFF2563EB),
            Color(0xFF1D4ED8),
            Color(0xFF1E3A8A),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF93C5FD).withValues(alpha: 0.6),
          width: 1.2,
        ),
        boxShadow: [
          const BoxShadow(
            color: Color(0xFF172554),
            offset: Offset(0, 3.2),
            blurRadius: 0,
          ),
          BoxShadow(
            color: const Color(0xFF1E40AF).withValues(alpha: 0.5),
            offset: const Offset(0, 4.5),
            blurRadius: 8,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _continueGame,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                // 3D Ruby Heart Emblem
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFF87171),
                        Color(0xFFEF4444),
                        Color(0xFFDC2626),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFCA5A5),
                      width: 0.8,
                    ),
                    boxShadow: [
                      const BoxShadow(
                        color: Color(0xFF991B1B),
                        offset: Offset(0, 1.8),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/icon/heart_icon.png',
                    width: 17,
                    height: 17,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'CONTINUE GAME',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.6,
                          shadows: [
                            Shadow(
                              color: Colors.black38,
                              blurRadius: 2,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        'Resume previous score & board',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFDBEAFE),
                        ),
                      ),
                    ],
                  ),
                ),
                // 3D Play Chip
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Colors.white,
                        Color(0xFFF1F5F9),
                        Color(0xFFE2E8F0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white,
                      width: 0.8,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0xFF94A3B8),
                        offset: Offset(0, 1.8),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Color(0xFF1D4ED8),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      _isContinueDismissed = true;
                    });
                  },
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(
                      'assets/icon/cross_icon.png',
                      width: 16,
                      height: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameModesCarousel(
    double screenHeight,
    bool isDark,
    PlayerProfile player,
  ) {
    // Balanced arcade card height centered with equal top and bottom margins
    final carouselH = (screenHeight * 0.28).clamp(200.0, 260.0);

    final cards = [
      // 1. NEW GAME
      GameModeCardData(
        title: 'NEW GAME',
        subtitle: 'Classic & Thematic Grid',
        badge: 'POPULAR 🔥',
        perks: const ['Shape Garden', 'Endless Play', 'High Scores'],
        iconAsset: 'assets/icon/add_icon.png',
        gradient: const [Color(0xFF34D399), Color(0xFF059669)],
        bevelColor: const Color(0xFF047857),
        onTap: _startNewGame,
      ),
      // 2. PUZZLE MODE
      GameModeCardData(
        title: 'PUZZLE MODE',
        subtitle:
            'Level ${player.highestPuzzleLevelCompleted + 1} • ${player.highestPuzzleLevelCompleted} cleared',
        badge: 'BRAIN TEASER 🧩',
        perks: const ['Daily Challenges', 'Star Targets', 'Milestones'],
        iconAsset: 'assets/icon/puzzle_icon.png',
        gradient: const [Color(0xFFFBBF24), Color(0xFFD97706)],
        bevelColor: const Color(0xFFB45309),
        onTap: _startPuzzleMode,
      ),
      // 3. SAGA JOURNEY
      GameModeCardData(
        title: 'SAGA JOURNEY',
        subtitle: '60+ Milestone Levels',
        badge: 'ADVENTURE 🗺️',
        perks: const ['Epic Worlds', 'Boss Levels', 'Unlock Relics'],
        iconData: Icons.explore_rounded,
        gradient: const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
        bevelColor: const Color(0xFF4C1D95),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SagaMapScreen()),
          );
        },
      ),
      // 4. RIVAL BATTLE
      GameModeCardData(
        title: 'RIVAL BATTLE',
        subtitle: 'Versus Online Bot',
        badge: '1v1 DUEL ⚔️',
        perks: const ['Fast Matches', 'Ranked Trophies', 'Win Coins'],
        iconData: Icons.sports_kabaddi_rounded,
        gradient: const [Color(0xFFEC4899), Color(0xFFBE185D)],
        bevelColor: const Color(0xFF9D174D),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BotBattleScreen()),
          );
        },
      ),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: GameModeCarousel(
        cards: cards,
        cardHeight: carouselH,
      ),
    );
  }

  Widget _buildBottomNav(bool isDark, {bool isCompact = false}) {
    final player = ref.watch(playerProvider);
    final inventory = StorageService().getPowerUpInventory();
    const powerUpPrices = {
      'hammer': 30,
      'shuffle': 40,
      'clearCol': 50,
      'clearRow': 50,
    };
    final themeReady = GameThemeConfig.builtIn.any(
      (theme) =>
          theme.id != GameThemeConfig.pastelToybox.id &&
          theme.id != player.currentSkin &&
          ((player.unlockedSkins.contains(theme.id)) ||
              (!player.unlockedSkins.contains(theme.id) &&
                  player.coins >= theme.shopPrice)),
    );
    final boosterReady = powerUpPrices.entries.any(
      (entry) =>
          (inventory[entry.key] ?? 0) <= 0 && player.coins >= entry.value,
    );
    return Container(
      margin: EdgeInsets.fromLTRB(18, 4, 18, isCompact ? 4 : 8),
      padding: EdgeInsets.symmetric(vertical: isCompact ? 6 : 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? const [Color(0xFF1B1E37), Color(0xFF101223)]
              : const [Colors.white, Color(0xFFF8FAFC)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.12)
              : Colors.white,
          width: 1.2,
        ),
        boxShadow: [
          // 3D Extruded bevel
          BoxShadow(
            color: isDark ? const Color(0xFF080912) : const Color(0xFFCBD5E1),
            offset: const Offset(0, 3.5),
            blurRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _NavButton(
            iconAsset: null,
            icon: Icons.home_rounded,
            label: 'Home',
            isActive: true,
            onTap: () {}, // Already on Home
          ),
          _NavButton(
            iconAsset: 'assets/icon/trophy_icon.png',
            label: 'Goals',
            isActive: false,
            onTap: () => Navigator.push(
              context,
              SlideFromRightRoute(page: const AchievementsScreen()),
            ),
          ),
          _NavButton(
            iconAsset: 'assets/icon/ranking_icon.png',
            label: 'Rankings',
            isActive: false,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LeaderboardScreen()),
            ),
          ),
          _NavButton(
            iconAsset: 'assets/icon/shop_icon.png',
            label: 'Shop',
            isActive: false,
            showBadge: themeReady || boosterReady,
            onTap: () => Navigator.push(
              context,
              SlideFromRightRoute(page: const ShopScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _startGame(
    GameMode mode, {
    bool forceSinglePlayer = false,
  }) async {
    final isTwoPlayer = !forceSinglePlayer && ref.read(isTwoPlayerProvider);

    if (isTwoPlayer) {
      // Start two player game (does not affect daily challenges / Continue)
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => TwoPlayerGameScreen(mode: mode)),
      ).then((_) {
        // Refresh daily challenge after game
        _initializeDailyChallenge();
      });
    } else {
      // Fresh single-player run: drop any prior Continue save immediately so
      // Home cannot resume a stale session if this run is abandoned mid-start.
      final gameNotifier = ref.read(gameProvider.notifier);
      await gameNotifier.clearSavedGame();
      if (!mounted) return;
      setState(() {
        _hasSavedGame = false;
      });
      gameNotifier.startGame(mode, playerLevel: ref.read(playerProvider).level);

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GameScreen(mode: mode, isResumed: false),
        ),
      ).then((_) {
        // Check for saved game and refresh daily challenge
        _checkSavedGame();
        _initializeDailyChallenge();
      });
    }
  }

  Future<void> _startDailyChallenge() async {
    if (_isStartingDailyChallenge) return;
    _isStartingDailyChallenge = true;

    try {
      final challengeService = DailyChallengeService();
      await challengeService.initialize();
      if (!mounted) return;

      final challenge = challengeService.currentChallenge;
      if (challenge == null || challenge.isCompleted) {
        await _initializeDailyChallenge();
        return;
      }

      final gameNotifier = ref.read(gameProvider.notifier);
      var resumed = false;
      if (await gameNotifier.hasChallengeGame()) {
        resumed = await gameNotifier.loadChallengeGame();
      }
      if (!mounted) return;

      if (!resumed) {
        gameNotifier.startGame(
          challenge.requiredMode ?? GameModes.classic,
          sessionKind: GameSessionKind.dailyChallenge,
          challengeProgressAnchor: challenge.currentProgress,
        );
      }
      final mode = resumed
          ? ref.read(gameProvider)?.mode
          : challenge.requiredMode ?? GameModes.classic;
      if (mode == null) {
        throw StateError('The saved daily challenge session has no game mode.');
      }

      setState(() {
        _dailyChallenge = challenge;
        _hasSavedDailyChallenge = false;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GameScreen(mode: mode, isDailyChallenge: true),
        ),
      );
      if (mounted) await _initializeDailyChallenge();
    } catch (error, stackTrace) {
      debugPrint('Could not start the daily challenge: $error\n$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not start today’s challenge.')),
        );
      }
    } finally {
      _isStartingDailyChallenge = false;
    }
  }

  void _continueGame() async {
    final gameNotifier = ref.read(gameProvider.notifier);
    final loaded = await gameNotifier.loadSavedGame();

    if (loaded) {
      final gameState = ref.read(gameProvider);
      if (gameState != null) {
        if (!mounted) return;
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GameScreen(mode: gameState.mode, isResumed: true),
          ),
        ).then((_) {
          _checkSavedGame();
          _initializeDailyChallenge();
        });
      }
    }
  }

  void _startNewGame() {
    // Show mode selection dialog
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _ModeSelectionSheet(
        onModeSelected: (mode) {
          Navigator.pop(context);
          _startGame(mode);
        },
      ),
    );
  }

  void _startPuzzleMode() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const VisualLevelMapScreen()),
    );
  }
}

class _ModeSelectionSheet extends StatelessWidget {
  final Function(GameMode) onModeSelected;

  const _ModeSelectionSheet({required this.onModeSelected});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Select Game Mode',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight,
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: GameModes.all.length,
                itemBuilder: (context, index) {
                  final mode = GameModes.all[index];
                  return _ModeListTile(
                    mode: mode,
                    onTap: () => onModeSelected(mode),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ModeListTile extends ConsumerWidget {
  final GameMode mode;
  final VoidCallback onTap;

  const _ModeListTile({required this.mode, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playerLevel = ref.watch(playerLevelProvider);
    final isUnlocked = playerLevel >= mode.unlockLevel;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListTile(
      onTap: isUnlocked ? onTap : null,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isUnlocked
              ? mode.accentColor.withOpacity(0.2)
              : Colors.grey.withOpacity(0.2),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          mode.icon,
          color: isUnlocked ? mode.accentColor : Colors.grey,
        ),
      ),
      title: Text(
        mode.name,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: isUnlocked
              ? (isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimaryLight)
              : Colors.grey,
        ),
      ),
      subtitle: Text(
        isUnlocked && mode.id == GameModes.thematic.id
            ? 'Default • 8×8 square at Levels 1–2; heart at 3, star at 6, smile at 11, cross at 16'
            : isUnlocked
            ? mode.description
            : 'Unlock at Level ${mode.unlockLevel}',
        style: TextStyle(
          fontSize: 12,
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
      ),
      trailing: isUnlocked
          ? Icon(Icons.arrow_forward_ios, color: mode.accentColor, size: 16)
          : const Icon(Icons.lock, color: Colors.grey, size: 16),
    );
  }
}

class _NavButton extends StatefulWidget {
  final String? iconAsset;
  final IconData? icon;
  final String label;
  final bool isActive;
  final bool showBadge;
  final VoidCallback onTap;

  const _NavButton({
    this.iconAsset,
    this.icon,
    required this.label,
    required this.isActive,
    this.showBadge = false,
    required this.onTap,
  });

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.showBadge) _pulseController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _NavButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showBadge && !oldWidget.showBadge) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.showBadge && oldWidget.showBadge) {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = Colors.blueAccent.shade200;
    final inactiveColor = isDark ? Colors.white54 : Colors.black87;
    final color = widget.isActive ? activeColor : inactiveColor;

    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon with glowing effect
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (widget.isActive)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: activeColor.withOpacity(0.5),
                            blurRadius: 12,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (widget.iconAsset != null)
                  Opacity(
                    opacity: widget.isActive ? 1.0 : 0.5,
                    child: Image.asset(
                      widget.iconAsset!,
                      width: 26,
                      height: 26,
                    ),
                  )
                else
                  Icon(widget.icon, color: color, size: 26),
                if (widget.showBadge)
                  Positioned(
                    top: -9,
                    right: -52,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) => Transform.scale(
                        scale: 0.97 + _pulseController.value * 0.04,
                        child: child,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE7D39C),
                          borderRadius: BorderRadius.circular(9),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFB99A58).withValues(
                                alpha: 0.2 + _pulseController.value * 0.12,
                              ),
                              blurRadius: 5,
                            ),
                          ],
                        ),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 3,
                          ),
                          child: Text(
                            'New Theme Ready!',
                            style: TextStyle(
                              color: Color(0xFF493C22),
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              widget.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: widget.isActive
                    ? FontWeight.bold
                    : FontWeight.normal,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            // Glowing underline indicator
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              height: 3,
              width: widget.isActive ? 20 : 0,
              decoration: BoxDecoration(
                color: activeColor,
                borderRadius: BorderRadius.circular(2),
                boxShadow: [
                  BoxShadow(
                    color: activeColor.withValues(alpha: 0.8),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ReviewPromptAction { writeReview, alreadyReviewed }

class _ReviewPromptDialog extends StatelessWidget {
  const _ReviewPromptDialog();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return AlertDialog(
      icon: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Icon(
            Icons.favorite_rounded,
            color: colors.onPrimaryContainer,
            size: 28,
          ),
        ),
      ),
      title: const Text(
        'Help us improve Block Streak',
        textAlign: TextAlign.center,
      ),
      content: Text(
        'Please help us improve the game by telling us about your experience. '
        'Your feedback helps shape what we build next.',
        textAlign: TextAlign.center,
        style: TextStyle(color: colors.onSurfaceVariant),
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () =>
                Navigator.pop(context, _ReviewPromptAction.writeReview),
            icon: const Icon(Icons.rate_review_rounded),
            label: const Text('Write a review'),
          ),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, _ReviewPromptAction.alreadyReviewed),
          child: const Text('I already reviewed'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Remind me in 7 days'),
        ),
      ],
    );
  }
}
