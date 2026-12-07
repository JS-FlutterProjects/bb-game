import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../services/effects_service.dart';

/// Teen-focused motivational messages per level tier.
/// Safe, positive, age-appropriate language only.
const List<String> _motivationalLines = [
  "You got this! 🔥",
  "Let's crush it! 💪",
  "Level up energy! ⚡",
  "New challenge awaits! 🎯",
  "Show what you've got! 🏆",
  "Keep the streak alive! 🌟",
  "Unstoppable! 🚀",
  "Built different! 💎",
  "On fire! 🔥🔥",
  "Main character energy! ✨",
  "Focus mode: ON! 🎮",
  "Let's gooo! 🎉",
  "No stopping you! 🌊",
  "Ready, set, dominate! 🏅",
  "Legend loading... 👑",
];

/// A full-screen animated overlay that welcomes the user to a new level.
///
/// Designed with vibrant, teen-appealing animations:
/// - Pulsing neon level badge with glow
/// - Staggered text fade-ins
/// - Floating emoji particles
/// - Auto-dismiss after a brief delay, or tap to skip
///
/// Usage:
/// ```dart
/// await showLevelWelcome(context: context, level: 5);
/// ```
Future<void> showLevelWelcome({
  required BuildContext context,
  required int level,
  Color? accentColor,
}) async {
  if (!context.mounted) return;

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.85),
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (dialogContext, anim, secondaryAnim) {
      return _LevelWelcomeContent(
        level: level,
        accentColor: accentColor ?? const Color(0xFF3B82F6),
        onDismiss: () {
          if (dialogContext.mounted && Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
        },
      );
    },
    transitionBuilder: (context, anim, secondaryAnim, child) {
      return FadeTransition(
        opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
        child: child,
      );
    },
  );
}

class _LevelWelcomeContent extends StatefulWidget {
  final int level;
  final Color accentColor;
  final VoidCallback onDismiss;

  const _LevelWelcomeContent({
    required this.level,
    required this.accentColor,
    required this.onDismiss,
  });

  @override
  State<_LevelWelcomeContent> createState() => _LevelWelcomeContentState();
}

class _LevelWelcomeContentState extends State<_LevelWelcomeContent>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _sequenceController;
  late AnimationController _particleController;

  late Animation<double> _badgeScale;
  late Animation<double> _badgeFade;
  late Animation<double> _titleFade;
  late Animation<Offset> _titleSlide;
  late Animation<double> _motivationalFade;
  late Animation<double> _tapHintFade;

  late String _motivationalText;
  late List<_FloatingParticle> _particles;
  Timer? _autoDismissTimer;

  @override
  void initState() {
    super.initState();

    // Pick a random motivational line
    final rng = math.Random();
    _motivationalText = _motivationalLines[rng.nextInt(_motivationalLines.length)];

    // Generate floating emoji particles
    _particles = List.generate(12, (_) => _FloatingParticle.random(rng));

    // Pulse animation for the level badge glow
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    // Sequential reveal animation
    _sequenceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    // Particle drift animation
    _particleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    )..repeat();

    // Badge: scale + fade in (0% - 35%)
    _badgeScale = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.0, 0.35, curve: Curves.elasticOut),
      ),
    );
    _badgeFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.0, 0.2, curve: Curves.easeOut),
      ),
    );

    // Title: slide up + fade in (20% - 50%)
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.2, 0.5, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.2, 0.5, curve: Curves.easeOutCubic),
      ),
    );

    // Motivational text: fade in (40% - 65%)
    _motivationalFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.4, 0.65, curve: Curves.easeOut),
      ),
    );

    // Tap hint: fade in (60% - 80%)
    _tapHintFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _sequenceController,
        curve: const Interval(0.6, 0.8, curve: Curves.easeOut),
      ),
    );

    _sequenceController.forward();

    // Haptic feedback on entrance
    EffectsService().heavyImpact();

    // Auto-dismiss after 3.5 seconds
    _autoDismissTimer = Timer(const Duration(milliseconds: 3500), () {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _autoDismissTimer?.cancel();
    _pulseController.dispose();
    _sequenceController.dispose();
    _particleController.dispose();
    super.dispose();
  }

  /// Returns a tier title for the level (teen-appealing labels).
  String _tierTitle(int level) {
    if (level <= 2) return 'ROOKIE';
    if (level <= 5) return 'GRINDER';
    if (level <= 10) return 'SKILLED';
    if (level <= 15) return 'PRO';
    if (level <= 20) return 'ELITE';
    if (level <= 30) return 'MASTER';
    return 'LEGEND';
  }

  Color _tierGlow(int level) {
    if (level <= 2) return const Color(0xFF38BDF8); // Cyan
    if (level <= 5) return const Color(0xFF34D399); // Emerald
    if (level <= 10) return const Color(0xFFFBBF24); // Amber
    if (level <= 15) return const Color(0xFFF97316); // Orange
    if (level <= 20) return const Color(0xFFEF4444); // Red
    if (level <= 30) return const Color(0xFFA855F7); // Purple
    return const Color(0xFFFFD700); // Gold
  }

  @override
  Widget build(BuildContext context) {
    final glow = _tierGlow(widget.level);
    final size = MediaQuery.sizeOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onDismiss,
      child: Material(
        color: Colors.transparent,
        child: SizedBox.expand(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // ── Floating Emoji Particles ──
              AnimatedBuilder(
                animation: _particleController,
                builder: (context, _) {
                  return CustomPaint(
                    size: size,
                    painter: _ParticlePainter(
                      particles: _particles,
                      progress: _particleController.value,
                      sequenceProgress: _sequenceController.value,
                    ),
                  );
                },
              ),

              // ── Main Content Column ──
              SafeArea(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: AnimatedBuilder(
                      animation: _sequenceController,
                      builder: (context, _) {
                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                      // Level Badge
                      FadeTransition(
                        opacity: _badgeFade,
                        child: ScaleTransition(
                          scale: _badgeScale,
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              final pulseValue = _pulseController.value;
                              return Container(
                                width: 130,
                                height: 130,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      glow.withValues(alpha: 0.4 + pulseValue * 0.2),
                                      glow.withValues(alpha: 0.1),
                                      Colors.transparent,
                                    ],
                                    stops: const [0.3, 0.7, 1.0],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: glow.withValues(
                                        alpha: 0.4 + pulseValue * 0.3,
                                      ),
                                      blurRadius: 40 + pulseValue * 20,
                                      spreadRadius: 8 + pulseValue * 8,
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Container(
                                    width: 90,
                                    height: 90,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [
                                          glow,
                                          glow.withValues(alpha: 0.7),
                                          widget.accentColor,
                                        ],
                                      ),
                                      border: Border.all(
                                        color: Colors.white.withValues(alpha: 0.6),
                                        width: 3,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: glow.withValues(alpha: 0.5),
                                          blurRadius: 16,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Text(
                                          'LVL',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white70,
                                            letterSpacing: 2,
                                          ),
                                        ),
                                        Text(
                                          '${widget.level}',
                                          style: const TextStyle(
                                            fontSize: 36,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            height: 1.0,
                                            shadows: [
                                              Shadow(
                                                color: Colors.black26,
                                                blurRadius: 8,
                                                offset: Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),

                      const SizedBox(height: 28),

                      // Title: "LEVEL X"
                      SlideTransition(
                        position: _titleSlide,
                        child: FadeTransition(
                          opacity: _titleFade,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Tier label
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: glow.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: glow.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Text(
                                  _tierTitle(widget.level),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w900,
                                    color: glow,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              // Main level heading
                              Text(
                                'LEVEL ${widget.level}',
                                style: TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  letterSpacing: 3,
                                  shadows: [
                                    Shadow(
                                      color: glow.withValues(alpha: 0.6),
                                      blurRadius: 20,
                                    ),
                                    const Shadow(
                                      color: Colors.black38,
                                      blurRadius: 10,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Motivational text
                      FadeTransition(
                        opacity: _motivationalFade,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            _motivationalText,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 36),

                      // Tap to continue hint
                      FadeTransition(
                        opacity: _tapHintFade,
                        child: AnimatedBuilder(
                          animation: _pulseController,
                          builder: (context, child) {
                            return Opacity(
                              opacity: 0.5 + _pulseController.value * 0.5,
                              child: child,
                            );
                          },
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.touch_app_rounded,
                                color: Colors.white54,
                                size: 18,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'TAP TO START',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white54,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    ),
  ),
),
);
  }
}

// ── Floating Particle Model ──

class _FloatingParticle {
  final double x; // 0.0 to 1.0 relative
  final double y;
  final double speed; // vertical drift speed multiplier
  final double size;
  final String emoji;
  final double phase; // animation phase offset

  const _FloatingParticle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.emoji,
    required this.phase,
  });

  factory _FloatingParticle.random(math.Random rng) {
    const emojis = ['⭐', '✨', '🔥', '💎', '🎮', '🏆', '⚡', '🌟', '💥', '🎯'];
    return _FloatingParticle(
      x: rng.nextDouble(),
      y: rng.nextDouble(),
      speed: 0.3 + rng.nextDouble() * 0.7,
      size: 14.0 + rng.nextDouble() * 12.0,
      emoji: emojis[rng.nextInt(emojis.length)],
      phase: rng.nextDouble() * math.pi * 2,
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final List<_FloatingParticle> particles;
  final double progress;
  final double sequenceProgress;

  _ParticlePainter({
    required this.particles,
    required this.progress,
    required this.sequenceProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (sequenceProgress < 0.15) return; // Don't show until badge appears

    final fadeIn = (sequenceProgress - 0.15).clamp(0.0, 0.3) / 0.3;

    for (final p in particles) {
      final yOffset = (progress * p.speed + p.phase) % 1.0;
      final x = p.x * size.width + math.sin(progress * math.pi * 2 + p.phase) * 20;
      final y = (1.0 - yOffset) * size.height;
      final alpha = (fadeIn * 0.6 * (1.0 - (yOffset - 0.5).abs() * 2).clamp(0.0, 1.0));

      if (alpha <= 0) continue;

      final textPainter = TextPainter(
        text: TextSpan(
          text: p.emoji,
          style: TextStyle(fontSize: p.size),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.saveLayer(
        Rect.fromLTWH(x - p.size, y - p.size, p.size * 3, p.size * 3),
        Paint()..color = Color.fromRGBO(255, 255, 255, alpha),
      );
      textPainter.paint(canvas, Offset(x, y));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => true;
}
