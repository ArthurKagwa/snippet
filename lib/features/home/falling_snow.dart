import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A light dusting of flakes over the home screen. One ticker, no blur,
/// and the layer never takes a tap. Motion stops when the system asks for
/// it, or when the app is not in the foreground.
class FallingSnow extends StatefulWidget {
  const FallingSnow({super.key});

  @override
  State<FallingSnow> createState() => _FallingSnowState();
}

class _FallingSnowState extends State<FallingSnow>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _flakes = 20;

  late final AnimationController _clock;
  var _background = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _drive();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _background = state != AppLifecycleState.resumed;
    _drive();
  }

  void _drive() {
    final still = _background || MediaQuery.disableAnimationsOf(context);
    if (still) {
      if (_clock.isAnimating) _clock.stop();
      return;
    }
    if (!_clock.isAnimating) _clock.repeat();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _clock,
            builder: (context, _) => CustomPaint(
              painter: _FlakePainter(still ? 0 : _clock.value, _flakes),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}

class _FlakePainter extends CustomPainter {
  const _FlakePainter(this.t, this.count);

  final double t;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paint = Paint()..color = const Color(0xB3FFF8F2);
    for (var i = 0; i < count; i++) {
      final lane = (i * 47 % 100) / 100;
      final drift = math.sin((t + i * 0.17) * math.pi * 2) * 8;
      final x = lane * size.width + drift;
      final speed = 0.55 + (i % 5) * 0.1;
      final y = ((t * speed + i / count) % 1) * size.height;
      final radius = 1.1 + (i % 3) * 0.55;
      canvas.drawCircle(Offset(x, y), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_FlakePainter old) => old.t != t;
}
