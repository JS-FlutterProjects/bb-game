import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/game_mode.dart';
import '../providers/providers.dart';
import '../services/storage_service.dart';
import '../utils/app_theme.dart';
import '../utils/slide_route.dart';
import 'achievements_screen.dart';
import 'bot_battle_screen.dart';
import 'game_screen.dart';
import 'leaderboard_screen.dart';
import 'saga_map_screen.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'stats_screen.dart';
import 'visual_level_map_screen.dart';

enum _TourDestination {
  classic,
  puzzle,
  stats,
  achievements,
  leaderboard,
  shop,
  settings,
  saga,
  botBattle,
}

class _TourStep {
  const _TourStep({
    required this.title,
    required this.description,
    required this.icon,
    this.destination,
  });

  final String title;
  final String description;
  final IconData icon;
  final _TourDestination? destination;
}

class GameTourScreen extends ConsumerStatefulWidget {
  const GameTourScreen({super.key, this.onStartClassic});

  final VoidCallback? onStartClassic;

  @override
  ConsumerState<GameTourScreen> createState() => _GameTourScreenState();
}

class _GameTourScreenState extends ConsumerState<GameTourScreen> {
  static const _steps = [
    _TourStep(
      title: 'Your game, your journey',
      description:
          'Welcome to Block Streak! Build a streak your way: play quick rounds, '
          'restore picture puzzles, take on daily goals, and collect rewards.',
      icon: Icons.auto_awesome_rounded,
    ),
    _TourStep(
      title: 'Classic modes',
      description:
          'Choose a board style and find your rhythm. Clear rows, columns, or '
          'squares, then plan ahead to keep your run alive.',
      icon: Icons.grid_on_rounded,
      destination: _TourDestination.classic,
    ),
    _TourStep(
      title: 'Puzzle Journey',
      description:
          'Rebuild colorful pictures by placing tiles in their matching spots. '
          'Levels add new patterns and achievable goals as you progress.',
      icon: Icons.extension_rounded,
      destination: _TourDestination.puzzle,
    ),
    _TourStep(
      title: 'A fresh daily challenge',
      description:
          'Look for the Daily Challenge card on Home. Its objective and progress '
          'update as you play, with a coin reward when you finish.',
      icon: Icons.today_rounded,
    ),
    _TourStep(
      title: 'Track your progress',
      description:
          'Your level, XP, best scores, and play history show how far you have '
          'come and what you can aim for next.',
      icon: Icons.insights_rounded,
      destination: _TourDestination.stats,
    ),
    _TourStep(
      title: 'Achievements',
      description:
          'Complete goals as you play and unlock badges for your milestones.',
      icon: Icons.emoji_events_rounded,
      destination: _TourDestination.achievements,
    ),
    _TourStep(
      title: 'Leaderboards',
      description:
          'Visit rankings to compare your progress with other players.',
      icon: Icons.leaderboard_rounded,
      destination: _TourDestination.leaderboard,
    ),
    _TourStep(
      title: 'Make it yours',
      description:
          'Browse the shop for visual rewards and customize the look of your '
          'game with the available themes.',
      icon: Icons.palette_rounded,
      destination: _TourDestination.shop,
    ),
    _TourStep(
      title: 'Play comfortably',
      description:
          'Settings let you adjust themes, sound, vibration, hints, animations, '
          'and higher-contrast blocks to suit your preferences.',
      icon: Icons.tune_rounded,
      destination: _TourDestination.settings,
    ),
    _TourStep(
      title: 'Saga Journey',
      description:
          'Follow the Saga map through a level-based adventure with milestones '
          'to reach along the way.',
      icon: Icons.explore_rounded,
      destination: _TourDestination.saga,
    ),
    _TourStep(
      title: 'Rival Battle',
      description:
          'Challenge the in-game rival when you are ready to test a different '
          'strategy.',
      icon: Icons.sports_kabaddi_rounded,
      destination: _TourDestination.botBattle,
    ),
  ];

  int _currentStep = 0;
  bool _isFinishing = false;

  Future<void> _finishTour() async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);
    final storage = StorageService();
    final saved = await storage.setGameTourCompleted(true);
    final pendingCleared = saved && await storage.setGameTourPending(false);
    if (!mounted) return;
    if (!saved || !pendingCleared) {
      setState(() => _isFinishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your tour progress.')),
      );
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _explore(_TourDestination? destination) async {
    if (destination == null) return;
    switch (destination) {
      case _TourDestination.classic:
        final onStartClassic = widget.onStartClassic;
        if (onStartClassic != null) {
          onStartClassic();
          return;
        }
        final gameNotifier = ref.read(gameProvider.notifier);
        await gameNotifier.clearSavedGame();
        if (!mounted) return;
        gameNotifier.startGame(GameModes.classic);
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GameScreen(mode: GameModes.classic),
          ),
        );
        return;
      case _TourDestination.puzzle:
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const VisualLevelMapScreen()));
        return;
      case _TourDestination.stats:
        await Navigator.of(
          context,
        ).push(SlideFromRightRoute(page: const StatsScreen()));
        return;
      case _TourDestination.achievements:
        await Navigator.of(
          context,
        ).push(SlideFromRightRoute(page: const AchievementsScreen()));
        return;
      case _TourDestination.leaderboard:
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const LeaderboardScreen()));
        return;
      case _TourDestination.shop:
        await Navigator.of(
          context,
        ).push(SlideFromRightRoute(page: const ShopScreen()));
        return;
      case _TourDestination.settings:
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
        return;
      case _TourDestination.saga:
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const SagaMapScreen()));
        return;
      case _TourDestination.botBattle:
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const BotBattleScreen()));
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = isDark
        ? (
            AppColors.backgroundDark,
            AppColors.surfaceDark,
            AppColors.textPrimaryDark,
            AppColors.textSecondaryDark,
          )
        : (
            AppColors.backgroundLight,
            AppColors.surfaceLight,
            AppColors.textPrimaryLight,
            AppColors.textSecondaryLight,
          );
    final step = _steps[_currentStep];
    final isLastStep = _currentStep == _steps.length - 1;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _finishTour();
      },
      child: Scaffold(
        backgroundColor: colors.$1,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 620;
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.stars_rounded,
                          color: Color(0xFF6C63FF),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'GAME TOUR',
                          style: TextStyle(
                            color: colors.$3,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _isFinishing ? null : _finishTour,
                          child: const Text('Skip tour'),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        24,
                        compact ? 12 : 28,
                        24,
                        16 + bottomInset,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight:
                              constraints.maxHeight - (compact ? 112 : 140),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Semantics(
                              label:
                                  'Tour step ${_currentStep + 1} of ${_steps.length}',
                              child: Row(
                                children: [
                                  Expanded(
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: LinearProgressIndicator(
                                        value:
                                            (_currentStep + 1) / _steps.length,
                                        minHeight: 7,
                                        backgroundColor: colors.$2,
                                        color: const Color(0xFF6C63FF),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    '${_currentStep + 1} / ${_steps.length}',
                                    style: TextStyle(
                                      color: colors.$4,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: compact ? 22 : 38),
                            Container(
                              width: compact ? 88 : 112,
                              height: compact ? 88 : 112,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF7C70FF),
                                    Color(0xFF4F46E5),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF6C63FF,
                                    ).withValues(alpha: 0.25),
                                    blurRadius: 28,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: Icon(
                                step.icon,
                                color: Colors.white,
                                size: compact ? 42 : 54,
                                semanticLabel: step.title,
                              ),
                            ),
                            SizedBox(height: compact ? 20 : 30),
                            Text(
                              step.title,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: colors.$3,
                                fontSize: compact ? 25 : 31,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 14),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 480),
                              child: Text(
                                step.description,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: colors.$4,
                                  fontSize: 16,
                                  height: 1.55,
                                ),
                              ),
                            ),
                            if (step.destination != null) ...[
                              const SizedBox(height: 26),
                              OutlinedButton.icon(
                                onPressed: () => _explore(step.destination),
                                icon: const Icon(Icons.open_in_new_rounded),
                                label: Text('Explore ${step.title}'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF6C63FF),
                                  side: const BorderSide(
                                    color: Color(0xFF6C63FF),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Row(
                      children: [
                        if (_currentStep > 0)
                          TextButton.icon(
                            onPressed: () => setState(() => _currentStep--),
                            icon: const Icon(Icons.arrow_back_rounded),
                            label: const Text('Back'),
                          )
                        else
                          const SizedBox(width: 80),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: _isFinishing
                              ? null
                              : isLastStep
                              ? _finishTour
                              : () => setState(() => _currentStep++),
                          icon: Icon(
                            isLastStep
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                          ),
                          label: Text(isLastStep ? 'Finish tour' : 'Next'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF6C63FF),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
