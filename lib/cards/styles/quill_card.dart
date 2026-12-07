import 'package:flutter/widgets.dart';

import '../../core/theme/snippet_fonts.dart';
import '../auto_fit_text.dart';
import '../card_content.dart';
import '../card_palette.dart';
import '../card_shape.dart';
import '../festive_ornament.dart';
import '../festive_state.dart';
import '../verse_reference.dart';
import '../verse_scale.dart';

/// Quill: a handwritten note in Caveat. A snowflake can sit above the verse
/// and disappears once the reading needs the room.
class QuillCard extends StatelessWidget {
  const QuillCard({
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
        : reading.span(28, 10);
    final ornament = reading.span(18, 0);
    final kind = FestiveState.kind('quill');
    final showMark = kind != null && ornament >= 10;
    return ColoredBox(
      color: palette.background,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: reading.span(24, 14),
          vertical: vertical,
        ),
        child: Column(
          children: [
            if (showMark) ...[
              FestiveOrnament(
                kind: kind,
                color: palette.accent,
                extent: ornament,
              ),
              SizedBox(height: reading.gap * 0.5),
            ],
            Flexible(
              child: AutoFitText(
                content.text,
                maxSize: reading.size,
                minSize: reading.minSize,
                textAlign: TextAlign.center,
                styleFor: (size) => SnippetFonts.caveatText(
                  size,
                  color: palette.ink,
                  height: reading.height,
                ),
              ),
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
                letterSpacing: size * 0.16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
