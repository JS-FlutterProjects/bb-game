import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../providers/providers.dart';
import '../services/services.dart';
import '../widgets/block_3d_cell.dart';
import '../widgets/instant_draggable.dart';
import '../widgets/screen_shake_wrapper.dart';
import '../widgets/tactile_particle_overlay.dart';
import '../widgets/gameplay_coach_mark.dart';

/// Simulated Rival Bot Battle Mode Screen ("Play Against Bot Rival")
class BotBattleScreen extends ConsumerStatefulWidget {
  const BotBattleScreen({super.key});

  @override
  ConsumerState<BotBattleScreen> createState() => _BotBattleScreenState();
}

class _BotBattleScreenState extends ConsumerState<BotBattleScreen> {
  final GlobalKey<ScreenShakeWrapperState> _shakeKey = GlobalKey();
  final GlobalKey<TactileParticleOverlayState> _particleKey = GlobalKey();
  final GlobalKey _gridKey = GlobalKey();

  int? _draggedPieceIndex;
  int? _hoveredRow;
  int? _hoveredCol;
  BlockPiece? _hoveredPiece;
  bool _isValidHover = false;
  double _currentCellSize = 0.0;
  bool _resultModalShown = false;

  static const double kDragYOffset = -70.0;

  @override
  void initState() {
    super.initState();
    AudioService().playBackgroundMusic();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final trophies = ref.read(sagaProvider).trophyPoints;
      ref
          .read(botBattleProvider.notifier)
          .startBattle(playerTrophies: trophies);
      unawaited(
        showGameplayCoachMark(
          context: context,
          modeId: 'bot-battle',
          modeName: 'Rival Battle',
          hasBoosters: false,
        ),
      );
    });
  }

  @override
  void dispose() {
    // BGM continues across screen transitions — don't stop it here
    super.dispose();
  }

  Future<bool> _checkInternetConnection() async {
    if (kIsWeb) return true;
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _onBattleOver(BotBattleState battle) {
    if (_resultModalShown) return;
    _resultModalShown = true;

    // Immediately stop background music on battle completion
    AudioService().stopBackgroundMusic();

    final isWin = battle.didPlayerWin;
    final target = battle.target;
    const int kVictoryBaseCoins = 10;

    if (isWin) {
      AudioService().playTriumphantFanfare();
      EffectsService().heavyImpact();
      // Victory in rival battle awards exactly 10 base coins
      ref.read(playerProvider.notifier).addCoins(kVictoryBaseCoins);
      ref.read(playerProvider.notifier).addXp(target.rewardXp);
      ref.read(sagaProvider.notifier).addTrophies(target.rewardTrophies);

      // Trigger celebratory screen fireworks and victory shake
      _shakeKey.currentState?.shake(intensity: 10.0);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final size = MediaQuery.sizeOf(context);
        _particleKey.currentState?.emitBurst(
          center: Offset(size.width * 0.28, size.height * 0.35),
          colors: const [
            Color(0xFFFFD700),
            Color(0xFFF59E0B),
            Color(0xFF38BDF8),
            Color(0xFFA855F7),
            Colors.white,
          ],
          count: 36,
        );
        _particleKey.currentState?.emitBurst(
          center: Offset(size.width * 0.72, size.height * 0.35),
          colors: const [
            Color(0xFFFFD700),
            Color(0xFF10B981),
            Color(0xFFEC4899),
            Color(0xFF6366F1),
            Colors.white,
          ],
          count: 36,
        );
      });
    } else {
      AudioService().playDefeatSound();
      EffectsService().heavyImpact();
      ref.read(playerProvider.notifier).addXp(15);
      ref.read(sagaProvider.notifier).addTrophies(-10);

      // Loss effect: heavy shudder screen shake to emphasize defeat impact
      _shakeKey.currentState?.shake(intensity: 14.0);
    }

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (dialogCtx, anim, secAnim) {
        int earnedCoins = isWin ? kVictoryBaseCoins : 0;
        bool isDoubling = false;
        bool hasDoubled = false;
        bool adFailed = false;

        return StatefulBuilder(
          builder: (dialogCtx, setDialogState) {
            return Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isWin
                        ? [const Color(0xFF1E3A8A), const Color(0xFF0F172A)]
                        : [const Color(0xFF4C0519), const Color(0xFF0F172A)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isWin ? Colors.amber : Colors.redAccent,
                    width: 2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (isWin ? Colors.amber : Colors.redAccent).withValues(
                        alpha: 0.4,
                      ),
                      blurRadius: 28,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (isWin ? Colors.amber : Colors.redAccent)
                              .withValues(alpha: 0.2),
                          border: Border.all(
                            color: isWin ? Colors.amber : Colors.redAccent,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          isWin
                              ? Icons.emoji_events_rounded
                              : Icons.heart_broken_rounded,
                          size: 56,
                          color: isWin ? Colors.amber : Colors.redAccent,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        isWin ? 'VICTORY!' : 'DEFEAT!',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: isWin ? Colors.amber : Colors.redAccent,
                          letterSpacing: 1.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        battle.winReason ??
                            (isWin
                                ? 'Outstanding play against ${battle.rival.username}!'
                                : 'Great effort! Rematch to reclaim your rank!'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Rewards container
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          children: [
                            Text(
                              isWin ? 'MATCH REWARDS EARNED' : 'MATCH OUTCOME',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isWin ? Colors.amber : Colors.white60,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: [
                                _buildRewardBadge(
                                  icon: Icons.star_rounded,
                                  iconColor: Colors.amber,
                                  value: isWin
                                      ? '+${target.rewardTrophies}'
                                      : '-10',
                                  label: 'Trophies',
                                  isPositive: isWin,
                                ),
                                _buildRewardBadge(
                                  icon: Icons.monetization_on_rounded,
                                  iconColor: const Color(0xFFFFD700),
                                  value: isWin ? '+$earnedCoins' : '+0',
                                  label: 'Coins',
                                  isPositive: isWin,
                                ),
                                _buildRewardBadge(
                                  icon: Icons.military_tech_rounded,
                                  iconColor: const Color(0xFF38BDF8),
                                  value: isWin ? '+${target.rewardXp}' : '+15',
                                  label: 'XP',
                                  isPositive: true,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Double Coins Rewarded Interstitial Section (Victory Only)
                      if (isWin) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: hasDoubled
                                  ? [
                                      const Color(0xFF065F46),
                                      const Color(0xFF047857),
                                    ]
                                  : [
                                      const Color(0xFF78350F),
                                      const Color(0xFFB45309),
                                    ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: hasDoubled
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFFFBBF24),
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: (hasDoubled ? Colors.green : Colors.amber)
                                    .withValues(alpha: 0.3),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.25),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      hasDoubled
                                          ? Icons.check_circle_rounded
                                          : Icons.bolt_rounded,
                                      color: hasDoubled
                                          ? const Color(0xFF6EE7B7)
                                          : const Color(0xFFFDE68A),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          hasDoubled
                                              ? 'VICTORY COINS DOUBLED!'
                                              : 'DOUBLE YOUR COINS (2X)?',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: hasDoubled
                                                ? const Color(0xFFA7F3D0)
                                                : const Color(0xFFFEF3C7),
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        Text(
                                          hasDoubled
                                              ? '+20 Coins secured in your wallet'
                                              : 'Watch a short video to turn +10 🪙 into +20 🪙!',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.white70,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  onPressed: (hasDoubled || isDoubling || adFailed)
                                      ? null
                                      : () async {
                                          final messenger =
                                              ScaffoldMessenger.of(context);

                                          setDialogState(() {
                                            isDoubling = true;
                                            adFailed = false;
                                          });

                                          // 1. Check network connectivity with fast timeout
                                          final isOnline =
                                              await _checkInternetConnection();
                                          if (!isOnline) {
                                            if (!mounted) return;
                                            setDialogState(() {
                                              isDoubling = false;
                                              adFailed = true;
                                            });
                                            messenger.showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Better luck for next time! Network connection unavailable.',
                                                ),
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                duration: Duration(seconds: 3),
                                              ),
                                            );
                                            return;
                                          }

                                          // 2. Play rewarded interstitial ad — try only once with 4s timeout
                                          final earnedReward =
                                              await BlockStreakAdManager
                                                  .instance
                                                  .showRewardedInterstitialOnce(
                                            timeout: const Duration(seconds: 4),
                                          );

                                          if (!mounted) return;

                                          if (earnedReward) {
                                            // Grant additional 10 coins, doubling total to 20
                                            await ref
                                                .read(playerProvider.notifier)
                                                .addCoins(kVictoryBaseCoins);
                                            AudioService()
                                                .playTriumphantFanfare();
                                            EffectsService().heavyImpact();

                                            setDialogState(() {
                                              isDoubling = false;
                                              hasDoubled = true;
                                              earnedCoins =
                                                  kVictoryBaseCoins * 2;
                                            });

                                            messenger.showSnackBar(
                                              SnackBar(
                                                content: Row(
                                                  children: const [
                                                    Icon(
                                                      Icons.stars_rounded,
                                                      color: Colors.amber,
                                                    ),
                                                    SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        'Victory coins doubled! +10 bonus coins awarded (Total: +20 🪙)!',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                backgroundColor:
                                                    Colors.green.shade600,
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                duration:
                                                    const Duration(seconds: 3),
                                              ),
                                            );
                                          } else {
                                            // Slow network or ad failed to load/display — tried only once
                                            setDialogState(() {
                                              isDoubling = false;
                                              adFailed = true;
                                            });
                                            messenger.showSnackBar(
                                              const SnackBar(
                                                content: Text(
                                                  'Better luck for next time!',
                                                ),
                                                behavior:
                                                    SnackBarBehavior.floating,
                                                duration: Duration(seconds: 3),
                                              ),
                                            );
                                          }
                                        },
                                  icon: isDoubling
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.black87,
                                          ),
                                        )
                                      : Icon(
                                          hasDoubled
                                              ? Icons.check
                                              : adFailed
                                                  ? Icons.info_outline
                                                  : Icons
                                                      .play_circle_fill_rounded,
                                          size: 16,
                                        ),
                                  label: Text(
                                    hasDoubled
                                        ? 'Coins Doubled (+20 🪙)'
                                        : isDoubling
                                            ? 'Loading Video...'
                                            : adFailed
                                                ? 'Better luck for next time'
                                                : 'Double to 20 Coins 🎬',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 13,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: hasDoubled
                                        ? const Color(0xFF10B981)
                                        : (adFailed
                                            ? Colors.grey.shade700
                                            : const Color(0xFFF59E0B)),
                                    foregroundColor: hasDoubled
                                        ? Colors.white
                                        : (adFailed
                                            ? Colors.white70
                                            : const Color(0xFF0F172A)),
                                    disabledBackgroundColor: hasDoubled
                                        ? const Color(0xFF047857)
                                        : Colors.grey.shade800,
                                    disabledForegroundColor: Colors.white70,
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    elevation: hasDoubled ? 0 : 2,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pop(dialogCtx);
                                Navigator.pop(context);
                              },
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white70,
                                side: const BorderSide(color: Colors.white24),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text(
                                'Exit Menu',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.pop(dialogCtx);
                                setState(() {
                                  _resultModalShown = false;
                                });
                                AudioService().playBackgroundMusic();
                                final trophies =
                                    ref.read(sagaProvider).trophyPoints;
                                ref
                                    .read(botBattleProvider.notifier)
                                    .startBattle(playerTrophies: trophies);
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isWin
                                    ? Colors.amber.shade600
                                    : const Color(0xFFEF4444),
                                foregroundColor: isWin
                                    ? Colors.black87
                                    : Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: Text(
                                isWin ? 'Next Match! ⚔️' : 'Rematch! 🔥',
                                style: const TextStyle(fontWeight: FontWeight.w900),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  static Widget _buildRewardBadge({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
    required bool isPositive,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: isPositive ? Colors.white : Colors.redAccent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: Colors.white54,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final battle = ref.watch(botBattleProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (battle != null && battle.isBattleOver && !_resultModalShown) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onBattleOver(battle);
      });
    }

    if (battle == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ScreenShakeWrapper(
      key: _shakeKey,
      child: Scaffold(
        backgroundColor: isDark
            ? const Color(0xFF0A0E1A)
            : const Color(0xFFEAF2F8),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'VERSUS BOT RIVAL',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              letterSpacing: 1,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          bottom: true,
          top: false,
          child: Stack(
            children: [
              Column(
                children: [
                  // Bot Rival Live Status Card & Mini Board
                  _buildRivalHeader(battle, isDark),

                  // Dynamic Match Objective Target Card & Dual Race Track
                  _buildTargetObjectiveCard(battle, isDark),

                  const Divider(
                    height: 8,
                    thickness: 1,
                    indent: 20,
                    endIndent: 20,
                  ),

                  // Player Active Game Board
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: _buildPlayerBoard(
                        battle,
                        isDark,
                        settings.colorblindHighContrast,
                      ),
                    ),
                  ),

                  // Player Available Piece Tray (with 16dp minimum Home Indicator safe buffer)
                  Flexible(
                    flex: 2,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: _buildPlayerPieceTray(
                        battle,
                        isDark,
                        settings.colorblindHighContrast,
                      ),
                    ),
                  ),
                ],
              ),

              // Particle blast overlay
              if (settings.showParticles)
                TactileParticleOverlay(key: _particleKey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRivalHeader(BotBattleState battle, bool isDark) {
    final rival = battle.rival;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF161F33) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.redAccent.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: Colors.redAccent.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Rival Avatar & Country Flag
          Stack(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.redAccent.withValues(alpha: 0.2),
                ),
                child: Image.asset(rival.avatarAsset, width: 28, height: 28),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Text(
                  rival.countryFlag,
                  style: const TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(width: 10),

          // Rival Info & Live Status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        rival.username,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '🏆 ${rival.trophyRating}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Colors.amber,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'YOU: ${battle.playerScore} pts  •  RIVAL: ${battle.botScore} pts (${battle.botStatusText})',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),

          // Mini Bot Live Board Preview
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: Colors.white12),
            ),
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: BotBattleNotifier.gridSize,
              ),
              itemCount:
                  BotBattleNotifier.gridSize * BotBattleNotifier.gridSize,
              itemBuilder: (context, idx) {
                final r = idx ~/ BotBattleNotifier.gridSize;
                final c = idx % BotBattleNotifier.gridSize;
                final filled = battle.botGrid[r][c] != null;
                return Container(
                  margin: const EdgeInsets.all(0.5),
                  color: filled
                      ? Colors.redAccent.shade200
                      : Colors.transparent,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetObjectiveCard(BotBattleState battle, bool isDark) {
    final target = battle.target;
    final rival = battle.rival;
    final isTimed = target.type == BattleTargetType.timedBlitz;
    final timeRem = battle.timeRemainingSeconds ?? 0;
    final isUrgentTime = isTimed && timeRem <= 20;

    final playerProg = target.calculateProgress(
      battle.playerScore,
      battle.playerLinesCleared,
      battle.playerCombo,
    );
    final botProg = target.calculateProgress(
      battle.botScore,
      battle.botLinesCleared,
      battle.botCombo,
    );

    final playerText = target.formatProgressText(
      battle.playerScore,
      battle.playerLinesCleared,
      battle.playerCombo,
    );
    final botText = target.formatProgressText(
      battle.botScore,
      battle.botLinesCleared,
      battle.botCombo,
    );

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: target.accentColor.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: target.accentColor.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Objective Badge, Target Text, Timer or Prize
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: target.accentColor.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: Icon(target.icon, size: 16, color: target.accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            target.title.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: target.accentColor,
                              letterSpacing: 0.8,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '+${target.rewardCoins}🪙 +${target.rewardTrophies}🏆',
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFFFD700),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      target.description,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isTimed)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (isUrgentTime
                                ? Colors.redAccent
                                : const Color(0xFFF43F5E))
                            .withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isUrgentTime
                          ? Colors.redAccent
                          : const Color(0xFFF43F5E),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_rounded,
                        size: 14,
                        color: isUrgentTime
                            ? Colors.redAccent
                            : const Color(0xFFF43F5E),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${timeRem ~/ 60}:${(timeRem % 60).toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: isUrgentTime
                              ? Colors.redAccent
                              : const Color(0xFFF43F5E),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),

          // Row 2: Live Dual Progress Labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'YOU: $playerText',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF38BDF8),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${rival.username}: $botText',
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF43F5E),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Dual Race Progress Track
          Row(
            children: [
              // Player Progress Bar (blue)
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(4),
                  ),
                  child: LinearProgressIndicator(
                    value: playerProg,
                    minHeight: 6,
                    backgroundColor: isDark ? Colors.white10 : Colors.black12,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFF38BDF8)),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.sports_score_rounded,
                  size: 14,
                  color: Colors.amber.shade400,
                ),
              ),
              // Bot Progress Bar (red/rose)
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.horizontal(
                    right: Radius.circular(4),
                  ),
                  child: LinearProgressIndicator(
                    value: botProg,
                    minHeight: 6,
                    backgroundColor: isDark ? Colors.white10 : Colors.black12,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFF43F5E)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerBoard(
    BotBattleState battle,
    bool isDark,
    bool colorblind,
  ) {
    const size = BotBattleNotifier.gridSize;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = math.min(
          constraints.maxWidth - 32,
          constraints.maxHeight - 20,
        );
        final cellSize = maxW / size;
        _currentCellSize = cellSize;

        return Container(
          key: _gridKey,
          width: maxW,
          height: maxW,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF161F33) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? Colors.white12 : Colors.black12,
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.08),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              for (int r = 0; r < size; r++)
                Expanded(
                  child: Row(
                    children: [
                      for (int c = 0; c < size; c++)
                        Expanded(
                          child: _buildCell(
                            r,
                            c,
                            battle.playerGrid[r][c],
                            isDark,
                            colorblind,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCell(
    int r,
    int c,
    int? colorIndex,
    bool isDark,
    bool colorblind,
  ) {
    bool isHighlighted = false;
    bool isValid = false;

    if (_hoveredPiece != null && _hoveredRow != null && _hoveredCol != null) {
      for (final cell in _hoveredPiece!.occupiedCells) {
        if (_hoveredRow! + cell.x == r && _hoveredCol! + cell.y == c) {
          isHighlighted = true;
          isValid = _isValidHover;
          break;
        }
      }
    }

    if (colorIndex == BotBattleNotifier.hazardColorIndex) {
      // Molten Hazard Block
      return Container(
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          color: const Color(0xFF475569),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.redAccent, width: 1.2),
        ),
        child: const Center(
          child: Icon(
            Icons.warning_amber_rounded,
            size: 14,
            color: Colors.orangeAccent,
          ),
        ),
      );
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
              colorblind: colorblind,
              isDark: isDark,
            ),
          ),
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.all(1.0),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: Colors.cyanAccent.withValues(alpha: 0.85),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.cyanAccent.withValues(alpha: 0.4),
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
      colorblind: colorblind,
      isDark: isDark,
      isHighlighted: isHighlighted,
      highlightColor: isHighlighted
          ? (isValid
                ? Colors.green.withValues(alpha: 0.35)
                : Colors.red.withValues(alpha: 0.35))
          : null,
    );
  }

  Widget _buildPlayerPieceTray(
    BotBattleState battle,
    bool isDark,
    bool colorblind,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableW = constraints.maxWidth;
        final availableH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : 120.0;

        final maxSlotH = availableH.clamp(0.0, 100.0);
        final maxSlotW = ((availableW - 48.0) / 3).clamp(0.0, 100.0);
        final slot = math.min(maxSlotW, maxSlotH);

        if (slot <= 0) return const SizedBox.shrink();

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(3, (index) {
              final piece = battle.playerPieces[index];
              if (piece == null) {
                return SizedBox(width: slot, height: slot);
              }

              return SizedBox(
                width: slot,
                height: slot,
                child: InstantDraggable<BlockPiece>(
                  data: piece,
                  dragAnchorStrategy: pointerDragAnchorStrategy,
                  onDragStarted: () {
                    setState(() => _draggedPieceIndex = index);
                    EffectsService().lightImpact();
                  },
                  onDragUpdate: (details) {
                    _updateHover(details.globalPosition, piece, battle);
                  },
                  onDragEnd: (details) async {
                    await _handleDrop(battle, piece);
                  },
                  feedback: Transform.translate(
                    offset: const Offset(0, kDragYOffset),
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, -0.5),
                      child: _buildDragFeedbackPiece(piece, slot, colorblind),
                    ),
                  ),
                  childWhenDragging: Opacity(
                    opacity: 0.3,
                    child: _buildPieceWidget(piece, 1.0, slot, colorblind),
                  ),
                  child: _buildPieceWidget(piece, 1.0, slot, colorblind),
                ),
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildPieceWidget(
    BlockPiece piece,
    double scale,
    double baseSlot,
    bool colorblind,
  ) {
    final maxSize = baseSlot * scale;
    final innerBox = (maxSize - 8.0).clamp(20.0, double.infinity);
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
                                elevated: scale > 1.0,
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

  Widget _buildDragFeedbackPiece(
    BlockPiece piece,
    double baseSlot,
    bool colorblind,
  ) {
    final cellSize = _currentCellSize > 0
        ? _currentCellSize
        : (baseSlot * 1.2) / 5;

    return Material(
      color: Colors.transparent,
      child: SizedBox(
        width: piece.width * cellSize,
        height: piece.height * cellSize,
        child: Center(
          child: Block3DPiece(
            shape: piece.shape,
            colorIndex: piece.colorIndex,
            colorblind: colorblind,
            cellSize: cellSize,
            elevated: true,
          ),
        ),
      ),
    );
  }

  void _updateHover(
    Offset globalTouchPos,
    BlockPiece piece,
    BotBattleState battle,
  ) {
    final renderBox = _gridKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.attached || _currentCellSize <= 0) {
      return;
    }

    final effectivePos = globalTouchPos + const Offset(0, kDragYOffset);
    final localPos = renderBox.globalToLocal(effectivePos);

    final int col = ((localPos.dx / _currentCellSize) - (piece.width / 2.0))
        .round()
        .clamp(0, BotBattleNotifier.gridSize - piece.width);
    final int row = ((localPos.dy / _currentCellSize) - (piece.height / 2.0))
        .round()
        .clamp(0, BotBattleNotifier.gridSize - piece.height);

    final canPlace = _canPlace(battle.playerGrid, piece, row, col);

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

  Future<void> _handleDrop(BotBattleState battle, BlockPiece piece) async {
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
    });

    if (targetRow != null &&
        targetCol != null &&
        isValid &&
        cachedIndex != null) {
      if (_canPlace(battle.playerGrid, piece, targetRow, targetCol)) {
        EffectsService().mediumImpact();
        await ref
            .read(botBattleProvider.notifier)
            .placePlayerPiece(cachedIndex, targetRow, targetCol);

        // Check if 2+ lines cleared to trigger screen shake and particle shards
        final updatedState = ref.read(botBattleProvider);
        if (updatedState != null &&
            updatedState.playerLinesCleared > battle.playerLinesCleared) {
          final deltaCleared =
              updatedState.playerLinesCleared - battle.playerLinesCleared;
          if (deltaCleared >= 2) {
            if (ref.read(settingsProvider).showAnimations) {
              _shakeKey.currentState?.shake(intensity: 8.0);
            }
            if (!mounted) return;
            if (ref.read(settingsProvider).showParticles) {
              final mediaSize = MediaQuery.sizeOf(context);
              _particleKey.currentState?.emitBurst(
                center: Offset(mediaSize.width / 2, mediaSize.height / 2),
                colors: [
                  Colors.orangeAccent,
                  Colors.yellowAccent,
                  Colors.cyanAccent,
                ],
              );
            }
          }
        }
      }
    }
  }

  bool _canPlace(List<List<int?>> grid, BlockPiece piece, int row, int col) {
    for (final cell in piece.occupiedCells) {
      final r = row + cell.x;
      final c = col + cell.y;
      if (r < 0 ||
          r >= BotBattleNotifier.gridSize ||
          c < 0 ||
          c >= BotBattleNotifier.gridSize) {
        return false;
      }
      if (grid[r][c] != null) return false;
    }
    return true;
  }
}
