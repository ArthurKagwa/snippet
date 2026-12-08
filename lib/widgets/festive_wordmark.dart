import 'package:flutter/material.dart';

import '../core/theme/snippet_colors.dart';
import '../core/theme/snippet_fonts.dart';

/// The header wordmark with a little snow on the tall letters, a fleck by
/// the full stop, and a frost highlight on that stop. The letters themselves
/// stay the ordinary Syne wordmark, so it still reads at header size.
class FestiveWordmark extends StatelessWidget {
  const FestiveWordmark({super.key, this.size = 25});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = SnippetFonts.display(
      size,
      color: c.white,
      letterSpacing: -size * 0.04,
      height: 1,
    ).copyWith(inherit: false, decoration: TextDecoration.none);
    final word = TextPainter(
      text: TextSpan(text: 'snippet', style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final caps = <Rect>[];
    for (final index in [2, 6]) {
      final boxes = word.getBoxesForSelection(
        TextSelection(baseOffset: index, extentOffset: index + 1),
      );
      if (boxes.isEmpty) continue;
      final box = boxes.first;
      caps.add(Rect.fromLTRB(box.left, box.top, box.right, box.bottom));
    }
    final wordWidth = word.width;
    final wordHeight = word.height;
    word.dispose();
    final dot = size * 0.29;
    return Semantics(
      header: true,
      label: 'Snippet',
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('snippet', style: style),
                const SizedBox(width: 2),
                Padding(
                  padding: EdgeInsets.only(bottom: size * 0.12),
                  child: Container(
                    width: dot,
                    height: dot,
                    decoration: BoxDecoration(
                      color: c.lime,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  key: const Key('festive-wordmark'),
                  painter: _WordFrostPainter(
                    caps: caps,
                    wordWidth: wordWidth,
                    wordHeight: wordHeight,
                    unit: size,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WordFrostPainter extends CustomPainter {
  const _WordFrostPainter({
    required this.caps,
    required this.wordWidth,
    required this.wordHeight,
    required this.unit,
  });

  final List<Rect> caps;
  final double wordWidth;
  final double wordHeight;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final snow = Paint()..color = const Color(0xFFF7FBFF);
    final cool = Paint()..color = const Color(0xFFD5E1EC);
    for (final box in caps) {
      final w = unit * 0.26;
      final h = unit * 0.14;
      final center = Offset(box.center.dx, box.top + h * 0.15);
      canvas.drawOval(
        Rect.fromCenter(
          center: center.translate(0, h * 0.2),
          width: w,
          height: h,
        ),
        cool,
      );
      canvas.drawOval(
        Rect.fromCenter(center: center, width: w * 0.72, height: h * 0.55),
        snow,
      );
    }
    final dot = unit * 0.29;
    final dotCenter = Offset(
      wordWidth + 2 + dot / 2,
      wordHeight - unit * 0.12 - dot / 2,
    );
    canvas.drawArc(
      Rect.fromCircle(center: dotCenter, radius: dot / 2),
      -2.5,
      1.15,
      false,
      Paint()
        ..color = const Color(0xE6FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 0.045
        ..strokeCap = StrokeCap.round,
    );
    _flake(canvas, dotCenter + Offset(unit * 0.22, -unit * 0.34), unit * 0.09);
    _flake(canvas, Offset(wordWidth * 0.38, -unit * 0.02), unit * 0.055);
  }

  void _flake(Canvas canvas, Offset center, double radius) {
    final paint = Paint()
      ..color = const Color(0xFFF4F8FC)
      ..strokeWidth = radius * 0.38
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      center + Offset(-radius, 0),
      center + Offset(radius, 0),
      paint,
    );
    canvas.drawLine(
      center + Offset(0, -radius),
      center + Offset(0, radius),
      paint,
    );
    final arm = radius * 0.62;
    canvas.drawLine(
      center + Offset(-arm, -arm),
      center + Offset(arm, arm),
      paint,
    );
    canvas.drawLine(
      center + Offset(arm, -arm),
      center + Offset(-arm, arm),
      paint,
    );
  }

  @override
  bool shouldRepaint(_WordFrostPainter old) =>
      old.unit != unit || old.wordWidth != wordWidth || old.caps != caps;
}
