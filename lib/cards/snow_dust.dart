import 'package:flutter/widgets.dart';

import 'card_content.dart';
import 'card_shape.dart';
import 'card_style_spec.dart';
import 'festive_state.dart';
import 'verse_scale.dart';

/// Styles that get a static rim of snow while the season is on.
const snowDustStyles = {'quill', 'psalter'};

/// Whether this card can spare a rim of snow. A tight reading, the same
/// test that drops a fleuron, leaves the verse the room.
bool showSnowDust(CardStyleSpec style, CardContent content, CardShape shape) {
  if (!snowDustStyles.contains(style.id)) return false;
  if (!FestiveState.spec.activeOn(FestiveState.day)) return false;
  final reading = VerseScales.forShape(style, content, shape);
  return reading.span(16, 0) >= 10;
}

/// A few static flakes in the outer margin. They stay off the verse.
class SnowDust extends StatelessWidget {
  const SnowDust({super.key, required this.background});

  final Color background;

  @override
  Widget build(BuildContext context) {
    final light = background.computeLuminance() < 0.45;
    final color = light ? const Color(0x99FFF8F2) : const Color(0x667A7468);
    return IgnorePointer(
      child: CustomPaint(
        painter: _DustPainter(color),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DustPainter extends CustomPainter {
  const _DustPainter(this.color);

  final Color color;

  static const _spots = <(double, double, double)>[
    (0.06, 0.05, 1.6),
    (0.14, 0.09, 1.1),
    (0.88, 0.06, 1.4),
    (0.94, 0.12, 1.0),
    (0.05, 0.92, 1.3),
    (0.12, 0.86, 1.0),
    (0.90, 0.90, 1.5),
    (0.84, 0.95, 1.1),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final spot in _spots) {
      canvas.drawCircle(
        Offset(spot.$1 * size.width, spot.$2 * size.height),
        spot.$3,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DustPainter old) => old.color != color;
}
