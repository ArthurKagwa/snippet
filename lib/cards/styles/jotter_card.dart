import 'package:flutter/widgets.dart';

import '../../core/theme/snippet_fonts.dart';
import '../auto_fit_text.dart';
import '../card_content.dart';
import '../card_palette.dart';
import '../card_shape.dart';
import '../verse_reference.dart';
import '../verse_scale.dart';

/// Jotter: Kalam on a plain ground, with a short rule under the verse.
class JotterCard extends StatelessWidget {
  const JotterCard({
    super.key,
    required this.content,
    required this.palette,
    required this.shape,
    required this.reading,
  });

  final CardContent content;
  final CardPalette palette;
  final CardShape shape;
  final VerseReading reading;

  @override
  Widget build(BuildContext context) {
    final vertical = shape == CardShape.feed
        ? reading.span(18, 8)
        : reading.span(30, 10);
    return ColoredBox(
      color: palette.background,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: reading.span(26, 14),
          vertical: vertical,
        ),
        child: Column(
          children: [
            Flexible(
              child: AutoFitText(
                content.text,
                maxSize: reading.size,
                minSize: reading.minSize,
                textAlign: TextAlign.center,
                styleFor: (size) => SnippetFonts.kalamText(
                  size,
                  color: palette.ink,
                  height: reading.height,
                ),
              ),
            ),
            SizedBox(height: reading.gap),
            SizedBox(
              width: reading.span(48, 28),
              height: 1.2,
              child: ColoredBox(color: palette.accent),
            ),
            SizedBox(height: reading.gap),
            VerseReference(
              reference: content.reference,
              translation: content.translation,
              upper: true,
              size: 8.5,
              textAlign: TextAlign.center,
              styleFor: (size) => SnippetFonts.monoText(
                size,
                color: palette.accent,
                letterSpacing: size * 0.14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
