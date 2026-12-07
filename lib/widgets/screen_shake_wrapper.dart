import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Snappy micro-shake wrapper using Matrix4 translation values.
/// Triggers on 2+ line clears and booster explosions.
class ScreenShakeWrapper extends StatefulWidget {
  final Widget child;
  final int trigger;

  const ScreenShakeWrapper({
    super.key,
    required this.child,
    this.trigger = 0,
  });

  @override
  ScreenShakeWrapperState createState() => ScreenShakeWrapperState();
}

class ScreenShakeWrapperState extends State<ScreenShakeWrapper>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  double _intensity = 6.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
  }

  @override
  void didUpdateWidget(ScreenShakeWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger) {
      shake();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Trigger micro-shake with configurable intensity
  void shake({double intensity = 6.0}) {
    _intensity = intensity;
    _controller.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        if (!_controller.isAnimating) {
          return child!;
        }

        final progress = _controller.value;
        // Decaying damped sine wave
        final decay = (1.0 - progress);
        final dx = math.sin(progress * math.pi * 8) * _intensity * decay;
        final dy = math.cos(progress * math.pi * 6) * (_intensity * 0.6) * decay;

        return Transform(
          transform: Matrix4.translationValues(dx, dy, 0.0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
