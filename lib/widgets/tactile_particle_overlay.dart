import 'dart:math' as math;
import 'package:flutter/material.dart';

class ShardParticle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  Color color;
  double opacity;
  double rotation;
  double rotationSpeed;

  ShardParticle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    this.opacity = 1.0,
    required this.rotation,
    required this.rotationSpeed,
  });
}

/// Controller to trigger particle bursts imperatively from anywhere in the screen.
class TactileParticleController {
  TactileParticleOverlayState? _state;

  void attach(TactileParticleOverlayState state) {
    _state = state;
  }

  void detach() {
    _state = null;
  }

  void emitAt(
    Offset center, {
    Color? color,
    List<Color>? colors,
    int count = 22,
  }) {
    final colorList = colors ?? (color != null ? [color] : const <Color>[]);
    _state?.emitBurst(center: center, colors: colorList, count: count);
  }
}

/// Lightweight CustomPainter particle burst overlay that shoots 15-25 sparkling shards.
class TactileParticleOverlay extends StatefulWidget {
  final TactileParticleController? controller;

  const TactileParticleOverlay({super.key, this.controller});

  @override
  TactileParticleOverlayState createState() => TactileParticleOverlayState();
}

class TactileParticleOverlayState extends State<TactileParticleOverlay>
    with SingleTickerProviderStateMixin {
  final List<ShardParticle> _particles = [];
  late AnimationController _controller;
  final math.Random _random = math.Random();

  @override
  void initState() {
    super.initState();
    widget.controller?.attach(this);
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _controller.addListener(() {
      final progress = _controller.value;
      for (final p in _particles) {
        p.x += p.vx;
        p.y += p.vy;
        p.vy += 0.4; // subtle gravity
        p.rotation += p.rotationSpeed;
        p.opacity = (1.0 - progress).clamp(0.0, 1.0);
      }
      setState(() {});
    });

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _particles.clear();
      }
    });
  }

  @override
  void didUpdateWidget(TactileParticleOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.detach();
      widget.controller?.attach(this);
    }
  }

  @override
  void dispose() {
    widget.controller?.detach();
    _controller.dispose();
    super.dispose();
  }

  /// Emit 15 to 25 sparkling colored shards radiating from blast coordinates
  void emitBurst({
    required Offset center,
    required List<Color> colors,
    int count = 22,
  }) {
    _particles.clear();
    final defaultColors = colors.isNotEmpty
        ? colors
        : [Colors.cyanAccent, Colors.amber, Colors.purpleAccent, Colors.orange];

    for (int i = 0; i < count; i++) {
      final angle = _random.nextDouble() * 2 * math.pi;
      final speed = 3.5 + _random.nextDouble() * 7.5;
      _particles.add(
        ShardParticle(
          x: center.dx,
          y: center.dy,
          vx: math.cos(angle) * speed,
          vy: math.sin(angle) * speed - 1.5,
          size: 4.0 + _random.nextDouble() * 6.0,
          color: defaultColors[_random.nextInt(defaultColors.length)],
          opacity: 1.0,
          rotation: _random.nextDouble() * math.pi,
          rotationSpeed: (_random.nextDouble() - 0.5) * 0.4,
        ),
      );
    }

    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (_particles.isEmpty) return const SizedBox.shrink();

    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: _ShardPainter(_particles),
      ),
    );
  }
}

class _ShardPainter extends CustomPainter {
  final List<ShardParticle> particles;

  _ShardPainter(this.particles);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    for (final p in particles) {
      if (p.opacity <= 0.01) continue;
      paint.color = p.color.withValues(alpha: p.opacity.clamp(0.0, 1.0));

      canvas.save();
      canvas.translate(p.x, p.y);
      canvas.rotate(p.rotation);

      // Draw diamond sparkling shard
      final path = Path()
        ..moveTo(0, -p.size)
        ..lineTo(p.size * 0.6, 0)
        ..lineTo(0, p.size)
        ..lineTo(-p.size * 0.6, 0)
        ..close();

      canvas.drawPath(path, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ShardPainter oldDelegate) => true;
}
