import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Instant Dopamine Event Model containing feedback text, points, and styling.
class DopamineEvent {
  final String praise;
  final int scoreDelta;
  final int combo;
  final List<Color> gradientColors;
  final Color shadowColor;
  final IconData icon;

  const DopamineEvent({
    required this.praise,
    required this.scoreDelta,
    this.combo = 1,
    required this.gradientColors,
    required this.shadowColor,
    required this.icon,
  });

  /// Factory to generate instant dopamine feedback based on the move outcome
  factory DopamineEvent.forMove({
    required int linesCleared,
    required int scoreDelta,
    required int combo,
    bool isSquareClear = false,
    Color? modeColor,
  }) {
    if (linesCleared >= 4) {
      return DopamineEvent(
        praise: 'UNBELIEVABLE QUAD! 💥',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: const [
          Color(0xFFFF007A),
          Color(0xFF7928CA),
          Color(0xFF00DFD8),
        ],
        shadowColor: const Color(0xFF7928CA),
        icon: Icons.auto_awesome_rounded,
      );
    } else if (linesCleared == 3) {
      return DopamineEvent(
        praise: 'TRIPLE SMASH! 🔥',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: const [
          Color(0xFFEA580C),
          Color(0xFFFBBF24),
        ],
        shadowColor: const Color(0xFFC2410C),
        icon: Icons.whatshot_rounded,
      );
    } else if (linesCleared == 2) {
      return DopamineEvent(
        praise: 'DOUBLE CLEAR! ⚡',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: const [
          Color(0xFF0284C7),
          Color(0xFF38BDF8),
        ],
        shadowColor: const Color(0xFF0369A1),
        icon: Icons.flash_on_rounded,
      );
    } else if (isSquareClear) {
      return DopamineEvent(
        praise: 'BOX CRUSH! 🪵',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: const [
          Color(0xFF8B4513),
          Color(0xFFD97706),
        ],
        shadowColor: const Color(0xFF78350F),
        icon: Icons.grid_view_rounded,
      );
    } else if (linesCleared == 1) {
      return DopamineEvent(
        praise: combo > 1 ? 'STREAK x$combo! ⚡' : 'NICE CLEAR! ✨',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: const [
          Color(0xFF059669),
          Color(0xFF34D399),
        ],
        shadowColor: const Color(0xFF047857),
        icon: combo > 1 ? Icons.bolt_rounded : Icons.star_rounded,
      );
    } else {
      // Normal placement points
      final accent = modeColor ?? const Color(0xFF3B82F6);
      return DopamineEvent(
        praise: '+$scoreDelta PTS',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: [
          accent,
          accent.withValues(alpha: 0.85),
        ],
        shadowColor: accent.withValues(alpha: 0.6),
        icon: Icons.add_circle_outline_rounded,
      );
    }
  }

  /// Factory for puzzle tile match dopamine feedback with streak support
  factory DopamineEvent.puzzleMatch({
    required int matchedCount,
    required int total,
    int streak = 1,
  }) {
    final hasStreak = streak > 1;
    return DopamineEvent(
      praise: hasStreak
          ? 'STREAK x$streak! ⚡ ($matchedCount/$total)'
          : 'TILE MATCHED! ✨ ($matchedCount/$total)',
      scoreDelta: 10 * (hasStreak ? streak : 1),
      combo: streak,
      gradientColors: hasStreak
          ? const [
              Color(0xFF0284C7),
              Color(0xFF38BDF8),
              Color(0xFF34D399),
            ]
          : const [
              Color(0xFF10B981),
              Color(0xFF34D399),
              Color(0xFF6EE7B7),
            ],
      shadowColor: const Color(0xFF059669),
      icon: hasStreak ? Icons.bolt_rounded : Icons.check_circle_rounded,
    );
  }

  /// Factory for puzzle progress milestones (50%, 75% mosaic restored)
  factory DopamineEvent.puzzleMilestone({
    required String title,
    required int percent,
  }) {
    return DopamineEvent(
      praise: title,
      scoreDelta: 25,
      combo: percent ~/ 10,
      gradientColors: percent >= 75
          ? const [
              Color(0xFFEA580C),
              Color(0xFFFBBF24),
              Color(0xFFFF007A),
            ]
          : const [
              Color(0xFF0284C7),
              Color(0xFF38BDF8),
              Color(0xFF8B5CF6),
            ],
      shadowColor: const Color(0xFFC2410C),
      icon: percent >= 75
          ? Icons.local_fire_department_rounded
          : Icons.stars_rounded,
    );
  }

  /// Factory for puzzle near-the-goal adrenaline dopamine feedback
  factory DopamineEvent.puzzleNearGoal({
    required int remaining,
    required int matchedCount,
    required int total,
  }) {
    if (remaining == 1) {
      return DopamineEvent(
        praise: 'FINAL PIECE! 🌟 JUST 1 STEP!',
        scoreDelta: 20,
        combo: matchedCount,
        gradientColors: const [
          Color(0xFFFF007A),
          Color(0xFFFFB800),
          Color(0xFFFF0055),
        ],
        shadowColor: const Color(0xFFFF0055),
        icon: Icons.local_fire_department_rounded,
      );
    } else if (remaining == 2) {
      return DopamineEvent(
        praise: 'ALMOST THERE! 🔥 2 TILES LEFT!',
        scoreDelta: 15,
        combo: matchedCount,
        gradientColors: const [
          Color(0xFFEA580C),
          Color(0xFFFBBF24),
        ],
        shadowColor: const Color(0xFFC2410C),
        icon: Icons.whatshot_rounded,
      );
    } else {
      return DopamineEvent(
        praise: 'NEAR THE GOAL! 🎯 $remaining STEPS LEFT!',
        scoreDelta: 10,
        combo: matchedCount,
        gradientColors: const [
          Color(0xFF0284C7),
          Color(0xFF38BDF8),
        ],
        shadowColor: const Color(0xFF0369A1),
        icon: Icons.track_changes_rounded,
      );
    }
  }

  /// Factory for puzzle pattern solved completion
  factory DopamineEvent.puzzleSolved() {
    return const DopamineEvent(
      praise: 'MASTERPIECE RESTORED! 🏆',
      scoreDelta: 50,
      combo: 10,
      gradientColors: [
        Color(0xFFFFD700),
        Color(0xFFFF8C00),
        Color(0xFFFF007A),
      ],
      shadowColor: Color(0xFFD97706),
      icon: Icons.emoji_events_rounded,
    );
  }

  // ─── Two-Player Mode Factories ──────────────────────────────────────────

  /// Team-colored dopamine feedback for two-player line clears and combos.
  /// Player 1 = Blue (#3B82F6), Player 2 = Red (#EF4444).
  factory DopamineEvent.forTwoPlayer({
    required int playerNumber,
    required int linesCleared,
    required int scoreDelta,
    required int combo,
  }) {
    final isP1 = playerNumber == 1;
    final tag = isP1 ? 'P1' : 'P2';
    final teamColor = isP1
        ? const Color(0xFF3B82F6) // Blue
        : const Color(0xFFEF4444); // Red
    final teamGlow = isP1
        ? const Color(0xFF60A5FA)
        : const Color(0xFFFCA5A5);

    if (linesCleared >= 4) {
      return DopamineEvent(
        praise: '$tag QUAD OBLITERATION! 💥',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: [
          teamColor,
          const Color(0xFFFF007A),
          const Color(0xFFFFD700),
        ],
        shadowColor: teamColor,
        icon: Icons.auto_awesome_rounded,
      );
    } else if (linesCleared >= 3) {
      return DopamineEvent(
        praise: '$tag TRIPLE SMASH! 🔥',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: [
          teamColor,
          const Color(0xFFFBBF24),
        ],
        shadowColor: teamColor,
        icon: Icons.whatshot_rounded,
      );
    } else if (linesCleared >= 2) {
      return DopamineEvent(
        praise: '$tag DOUBLE CLEAR! ⚡',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: [teamColor, teamGlow],
        shadowColor: teamColor,
        icon: Icons.flash_on_rounded,
      );
    } else if (combo > 1) {
      return DopamineEvent(
        praise: '$tag STREAK x$combo! ⚡',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: [teamColor, teamGlow],
        shadowColor: teamColor,
        icon: Icons.bolt_rounded,
      );
    } else if (linesCleared == 1) {
      return DopamineEvent(
        praise: '$tag NICE CLEAR! ✨',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: [teamColor, teamGlow],
        shadowColor: teamColor,
        icon: Icons.star_rounded,
      );
    } else {
      // Placement points
      return DopamineEvent(
        praise: '$tag +$scoreDelta PTS',
        scoreDelta: scoreDelta,
        combo: combo,
        gradientColors: [
          teamColor,
          teamColor.withValues(alpha: 0.85),
        ],
        shadowColor: teamColor.withValues(alpha: 0.6),
        icon: Icons.add_circle_outline_rounded,
      );
    }
  }

  /// Victory celebration dopamine for two-player match end.
  factory DopamineEvent.twoPlayerVictory({required int winningPlayer}) {
    if (winningPlayer == 0) {
      // Draw
      return const DopamineEvent(
        praise: "IT'S A DRAW! 🤝",
        scoreDelta: 0,
        combo: 5,
        gradientColors: [
          Color(0xFFFBBF24),
          Color(0xFFF59E0B),
          Color(0xFFD97706),
        ],
        shadowColor: Color(0xFFD97706),
        icon: Icons.handshake_rounded,
      );
    }
    final isP1 = winningPlayer == 1;
    final teamColor = isP1
        ? const Color(0xFF3B82F6)
        : const Color(0xFFEF4444);
    return DopamineEvent(
      praise: 'PLAYER $winningPlayer WINS! 🏆',
      scoreDelta: 100,
      combo: 10,
      gradientColors: [
        const Color(0xFFFFD700),
        teamColor,
        const Color(0xFFFF8C00),
      ],
      shadowColor: teamColor,
      icon: Icons.emoji_events_rounded,
    );
  }

  /// Factory for special puzzle curiosity task achievement
  factory DopamineEvent.puzzleSpecialTask({
    required String taskName,
    int bonus = 50,
  }) {
    return DopamineEvent(
      praise: '$taskName COMPLETED! 💎',
      scoreDelta: bonus,
      combo: 1,
      gradientColors: const [
        Color(0xFF8B5CF6),
        Color(0xFFEC4899),
        Color(0xFFF59E0B),
      ],
      shadowColor: const Color(0xFF7C3AED),
      icon: Icons.workspace_premium_rounded,
    );
  }
}

/// Dynamic, bouncy floating dopamine badge with elastic spring, comic tilt,
/// and smooth upward fade for instant player satisfaction.
class JuicyDopamineOverlay extends StatefulWidget {
  final DopamineEvent event;
  final VoidCallback onDismissed;

  const JuicyDopamineOverlay({
    super.key,
    required this.event,
    required this.onDismissed,
  });

  @override
  State<JuicyDopamineOverlay> createState() => _JuicyDopamineOverlayState();
}

class _JuicyDopamineOverlayState extends State<JuicyDopamineOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<Offset> _floatAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );

    // Elastic pop in 0.0 - 0.28
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.3, end: 1.22)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.22, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.85)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 20,
      ),
    ]).animate(_animController);

    // Smooth upward drift
    _floatAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: const Offset(0, -0.3),
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    // Fade out towards the end
    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        weight: 15,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 60,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0),
        weight: 25,
      ),
    ]).animate(_animController);

    _animController.forward().then((_) {
      if (mounted) widget.onDismissed();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;

    return IgnorePointer(
      child: Center(
        child: SlideTransition(
          position: _floatAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: FadeTransition(
              opacity: _opacityAnimation,
              child: Transform.rotate(
                angle: (event.scoreDelta % 2 == 0 ? -0.04 : 0.04) * math.pi,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: event.gradientColors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.9),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: event.shadowColor.withValues(alpha: 0.65),
                        blurRadius: 18,
                        spreadRadius: 2,
                        offset: const Offset(0, 5),
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        event.icon,
                        size: 22,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        event.praise,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 0.8,
                          shadows: [
                            Shadow(
                              color: Colors.black45,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                      ),
                      if (event.scoreDelta > 0 && !event.praise.contains('+')) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '+${event.scoreDelta}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Floating Multiplier & Combo Badge ("+480 COMBO x3!", "SUPER BLAST!")
class FloatingComboBadge extends StatelessWidget {
  final String text;
  final Offset position;
  final Color accentColor;
  final double animationValue; // 0.0 to 1.0

  const FloatingComboBadge({
    super.key,
    required this.text,
    required this.position,
    required this.accentColor,
    required this.animationValue,
  });

  @override
  Widget build(BuildContext context) {
    if (animationValue >= 1.0) return const SizedBox.shrink();

    // Scale pop in the first 25% of duration, then float up and fade
    final scale = animationValue < 0.25
        ? (animationValue / 0.25) * 1.3
        : 1.3 - ((animationValue - 0.25) * 0.4);
    final opacity = animationValue < 0.7
        ? 1.0
        : (1.0 - (animationValue - 0.7) / 0.3).clamp(0.0, 1.0);
    final floatY = position.dy - (animationValue * 60);

    return Positioned(
      left: position.dx - 100,
      top: floatY,
      width: 200,
      child: IgnorePointer(
        child: Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: scale.clamp(0.6, 1.4),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      accentColor,
                      accentColor.withValues(alpha: 0.85),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.55),
                      blurRadius: 14,
                      spreadRadius: 2,
                      offset: const Offset(0, 3),
                    ),
                  ],
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.9),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: 0.8,
                    shadows: [
                      Shadow(
                        color: Colors.black45,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
