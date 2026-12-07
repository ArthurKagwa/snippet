import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:rc_contract/rc_contract.dart';

/// A small seasonal mark drawn in code. It stays inside [extent] and never
/// hangs into the verse; the card omits it once [extent] is too small.
class FestiveOrnament extends StatelessWidget {
  const FestiveOrnament({
    super.key,
    required this.kind,
    required this.color,
    required this.extent,
  });

  final OrnamentKind kind;
  final Color color;
  final double extent;

  @override
  Widget build(BuildContext context) {
    final width = kind == OrnamentKind.holly ? extent * 1.8 : extent;
    return SizedBox(
      width: width,
      height: extent,
      child: CustomPaint(painter: _OrnamentPainter(kind, color)),
    );
  }
}

class _OrnamentPainter extends CustomPainter {
  const _OrnamentPainter(this.kind, this.color);

  final OrnamentKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    switch (kind) {
      case OrnamentKind.star:
        canvas.drawPath(_star(size), paint);
      case OrnamentKind.holly:
        _holly(canvas, size, paint);
      case OrnamentKind.snowflake:
        _snow(canvas, size, paint);
    }
  }

  Path _star(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = size.shortestSide * 0.48;
    final inner = outer * 0.4;
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final radius = i.isEven ? outer : inner;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final point = center + Offset(math.cos(angle), math.sin(angle)) * radius;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  void _holly(Canvas canvas, Size size, Paint paint) {
    final height = size.height;
    final mid = size.width / 2;
    final leaf = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (final direction in [1.0, -1.0]) {
      final path = Path()
        ..moveTo(mid, height * 0.72)
        ..cubicTo(
          mid + direction * height * 0.15,
          height * 0.15,
          mid + direction * height * 0.85,
          height * 0.2,
          mid + direction * height * 0.55,
          height * 0.78,
        )
        ..cubicTo(
          mid + direction * height * 0.35,
          height * 0.95,
          mid + direction * height * 0.1,
          height * 0.9,
          mid,
          height * 0.72,
        )
        ..close();
      canvas.drawPath(path, leaf);
    }
    for (final dx in [-0.22, 0.0, 0.22]) {
      canvas.drawCircle(
        Offset(mid + dx * height, height * 0.78),
        height * 0.1,
        paint,
      );
    }
  }

  void _snow(Canvas canvas, Size size, Paint paint) {
    final center = Offset(size.width / 2, size.height / 2);
    final arm = size.shortestSide * 0.46;
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, size.shortestSide * 0.06)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      final tip = center + Offset(math.cos(angle), math.sin(angle)) * arm;
      canvas.drawLine(center, tip, paint);
      final branch = center + (tip - center) * 0.62;
      final side = Offset(-math.sin(angle), math.cos(angle)) * arm * 0.22;
      canvas.drawLine(branch, branch + side, paint);
      canvas.drawLine(branch, branch - side, paint);
    }
  }

  @override
  bool shouldRepaint(_OrnamentPainter old) =>
      old.kind != kind || old.color != color;
}
