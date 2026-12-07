import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Particle effect for celebrating achievements
class Particle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double opacity;
  double rotation;
  double rotationSpeed;

  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    this.opacity = 1.0,
    this.rotation = 0.0,
    this.rotationSpeed = 0.0,
  });
}

/// Effects service for haptic feedback and particle animations
class EffectsService {
  static final EffectsService _instance = EffectsService._internal();
  factory EffectsService() => _instance;
  EffectsService._internal();

  final Random _random = Random();
  bool _vibrationEnabled = true;

  bool get isVibrationEnabled => _vibrationEnabled;

  void setVibrationEnabled(bool enabled) {
    _vibrationEnabled = enabled;
  }

  // Haptic Feedback Methods

  /// Light impact for minor interactions
  Future<void> lightImpact() async {
    if (_vibrationEnabled) await HapticFeedback.lightImpact();
  }

  /// Medium impact for standard interactions
  Future<void> mediumImpact() async {
    if (_vibrationEnabled) await HapticFeedback.mediumImpact();
  }

  /// Heavy impact for major interactions
  Future<void> heavyImpact() async {
    if (_vibrationEnabled) await HapticFeedback.heavyImpact();
  }

  /// Selection click for UI selections
  Future<void> selectionClick() async {
    if (_vibrationEnabled) await HapticFeedback.selectionClick();
  }

  Future<void> vibrate() async {
    if (_vibrationEnabled) await HapticFeedback.vibrate();
  }

  /// Success feedback for achievements
  Future<void> success() async {
    await mediumImpact();
    Future.delayed(const Duration(milliseconds: 50), () {
      lightImpact();
    });
  }

  /// Level up celebration feedback
  void levelUp() {
    for (int i = 0; i < 3; i++) {
      Future.delayed(Duration(milliseconds: i * 100), () {
        mediumImpact();
      });
    }
  }

  /// Game over feedback
  Future<void> gameOver() async {
    await heavyImpact();
  }

  // Particle Generation Methods

  /// Generate particles for line clear celebration
  List<Particle> generateLineClearParticles({
    required int row,
    required int gridWidth,
    required double cellSize,
  }) {
    final particles = <Particle>[];
    final colors = [
      Colors.yellow,
      Colors.orange,
      Colors.red,
      Colors.pink,
      Colors.purple,
    ];

    for (int col = 0; col < gridWidth; col++) {
      // Generate particles for each cleared cell
      for (int i = 0; i < 5; i++) {
        particles.add(
          Particle(
            x: col * cellSize + cellSize / 2,
            y: row * cellSize + cellSize / 2,
            vx: (_random.nextDouble() - 0.5) * 8,
            vy: (_random.nextDouble() - 0.5) * 8 - 2,
            size: _random.nextDouble() * 6 + 2,
            color: colors[_random.nextInt(colors.length)],
            opacity: 1.0,
            rotation: _random.nextDouble() * 360,
            rotationSpeed: (_random.nextDouble() - 0.5) * 10,
          ),
        );
      }
    }

    return particles;
  }

  /// Generate particles for piece placement
  List<Particle> generatePlaceParticles({
    required double x,
    required double y,
    required Color color,
  }) {
    final particles = <Particle>[];

    for (int i = 0; i < 8; i++) {
      particles.add(
        Particle(
          x: x,
          y: y,
          vx: (_random.nextDouble() - 0.5) * 4,
          vy: (_random.nextDouble() - 0.5) * 4,
          size: _random.nextDouble() * 4 + 1,
          color: color,
          opacity: 0.8,
          rotation: _random.nextDouble() * 360,
          rotationSpeed: (_random.nextDouble() - 0.5) * 5,
        ),
      );
    }

    return particles;
  }

  /// Generate celebration particles for achievements/level up
  List<Particle> generateCelebrationParticles({
    required double centerX,
    required double centerY,
    int count = 50,
  }) {
    final particles = <Particle>[];
    final colors = [
      const Color(0xFFFF6B6B),
      const Color(0xFF4ECDC4),
      const Color(0xFFFFE66D),
      const Color(0xFF95E1D3),
      const Color(0xFFF38181),
      const Color(0xFFAA96DA),
      const Color(0xFFFCBAD3),
      const Color(0xFFFFD93D),
    ];

    for (int i = 0; i < count; i++) {
      final angle = (_random.nextDouble() * 360) * (pi / 180);
      final velocity = _random.nextDouble() * 10 + 5;

      particles.add(
        Particle(
          x: centerX,
          y: centerY,
          vx: cos(angle) * velocity,
          vy: sin(angle) * velocity - 5,
          size: _random.nextDouble() * 8 + 4,
          color: colors[_random.nextInt(colors.length)],
          opacity: 1.0,
          rotation: _random.nextDouble() * 360,
          rotationSpeed: (_random.nextDouble() - 0.5) * 15,
        ),
      );
    }

    return particles;
  }

  /// Generate star particles for level completion
  List<Particle> generateStarParticles({
    required double centerX,
    required double centerY,
    int starCount = 3,
  }) {
    final particles = <Particle>[];

    for (int i = 0; i < starCount; i++) {
      final angle = (i / starCount) * 2 * pi - pi / 2;

      particles.add(
        Particle(
          x: centerX,
          y: centerY,
          vx: cos(angle) * 3,
          vy: sin(angle) * 3 - 2,
          size: 24,
          color: Colors.amber,
          opacity: 0,
          rotation: 0,
          rotationSpeed: 5,
        ),
      );
    }

    return particles;
  }
}

/// Animated particle widget
class ParticleAnimation extends StatefulWidget {
  final List<Particle> particles;
  final VoidCallback? onComplete;
  final Duration duration;

  const ParticleAnimation({
    super.key,
    required this.particles,
    this.onComplete,
    this.duration = const Duration(milliseconds: 1500),
  });

  @override
  State<ParticleAnimation> createState() => _ParticleAnimationState();
}

class _ParticleAnimationState extends State<ParticleAnimation>
    with TickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);

    _controller.addListener(() {
      setState(() {
        for (final particle in widget.particles) {
          // Update position
          particle.x += particle.vx;
          particle.y += particle.vy;

          // Apply gravity
          particle.vy += 0.3;

          // Update rotation
          particle.rotation += particle.rotationSpeed;

          // Fade out
          particle.opacity = 1.0 - _controller.value;

          // Air resistance
          particle.vx *= 0.98;
          particle.vy *= 0.98;
        }
      });
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: ParticlePainter(
        particles: widget.particles,
        progress: _controller.value,
      ),
    );
  }
}

/// Painter for rendering particles
class ParticlePainter extends CustomPainter {
  final List<Particle> particles;
  final double progress;

  ParticlePainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      if (particle.opacity <= 0) continue;

      final paint = Paint()
        ..color = particle.color.withOpacity(particle.opacity)
        ..style = PaintingStyle.fill;

      // Draw particle
      canvas.save();
      canvas.translate(particle.x, particle.y);
      canvas.rotate(particle.rotation * (pi / 180));

      // Draw star shape for larger particles
      if (particle.size > 15) {
        _drawStar(canvas, 0, 0, particle.size / 2, paint);
      } else {
        // Draw circle for smaller particles
        canvas.drawCircle(Offset.zero, particle.size / 2, paint);
      }

      canvas.restore();
    }
  }

  void _drawStar(
    Canvas canvas,
    double cx,
    double cy,
    double outerRadius,
    Paint paint,
  ) {
    const int points = 5;
    const double innerRadius = 0.4;

    final path = Path();
    for (int i = 0; i < points * 2; i++) {
      final radius = i % 2 == 0 ? outerRadius : outerRadius * innerRadius;
      final angle = (i * pi / points) - pi / 2;
      final x = cx + cos(angle) * radius;
      final y = cy + sin(angle) * radius;

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// Widget that shows a floating +X text animation
/// Can be used standalone or inside a Stack (no Positioned dependency)
class FloatingText extends StatefulWidget {
  final String text;
  final Color color;
  final double fontSize;
  final VoidCallback? onComplete;

  const FloatingText({
    super.key,
    required this.text,
    required this.color,
    this.fontSize = 24,
    this.onComplete,
  });

  @override
  State<FloatingText> createState() => _FloatingTextState();
}

class _FloatingTextState extends State<FloatingText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _slideAnimation = Tween<double>(
      begin: 0,
      end: -50,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _fadeAnimation = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 1, curve: Curves.easeOut),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.5, end: 1.2).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOutBack),
      ),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: Opacity(
              opacity: _fadeAnimation.value.clamp(0.0, 1.0),
              child: Text(
                widget.text,
                style: TextStyle(
                  fontSize: widget.fontSize,
                  fontWeight: FontWeight.w900,
                  color: widget.color,
                  shadows: [
                    Shadow(color: widget.color.withOpacity(0.5), blurRadius: 8),
                    Shadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Line clear flash overlay widget
/// Shows a bright flash across cleared rows/columns
class LineClearFlash extends StatefulWidget {
  final Set<int> rows;
  final Set<int> cols;
  final int gridRows;
  final int gridCols;
  final double cellSize;
  final Color flashColor;
  final VoidCallback? onComplete;

  const LineClearFlash({
    super.key,
    required this.rows,
    required this.cols,
    required this.gridRows,
    required this.gridCols,
    required this.cellSize,
    this.flashColor = Colors.white,
    this.onComplete,
  });

  @override
  State<LineClearFlash> createState() => _LineClearFlashState();
}

class _LineClearFlashState extends State<LineClearFlash>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final opacity = (1.0 - _controller.value).clamp(0.0, 1.0);
        return CustomPaint(
          size: Size(
            widget.gridCols * widget.cellSize,
            widget.gridRows * widget.cellSize,
          ),
          painter: _LineClearPainter(
            rows: widget.rows,
            cols: widget.cols,
            cellSize: widget.cellSize,
            gridRows: widget.gridRows,
            gridCols: widget.gridCols,
            flashColor: widget.flashColor,
            opacity: opacity,
          ),
        );
      },
    );
  }
}

class _LineClearPainter extends CustomPainter {
  final Set<int> rows;
  final Set<int> cols;
  final double cellSize;
  final int gridRows;
  final int gridCols;
  final Color flashColor;
  final double opacity;

  _LineClearPainter({
    required this.rows,
    required this.cols,
    required this.cellSize,
    required this.gridRows,
    required this.gridCols,
    required this.flashColor,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = flashColor.withOpacity(opacity * 0.6)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

    // Draw flash for each cleared row
    for (final row in rows) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, row * cellSize, gridCols * cellSize, cellSize),
          const Radius.circular(4),
        ),
        paint,
      );
    }

    // Draw flash for each cleared column
    for (final col in cols) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(col * cellSize, 0, cellSize, gridRows * cellSize),
          const Radius.circular(4),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LineClearPainter old) => opacity != old.opacity;
}
