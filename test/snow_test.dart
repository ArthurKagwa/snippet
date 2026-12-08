import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rc_contract/rc_contract.dart';
import 'package:snippet/cards/card_catalog.dart';
import 'package:snippet/cards/card_content.dart';
import 'package:snippet/cards/card_measure.dart';
import 'package:snippet/cards/card_palette.dart';
import 'package:snippet/cards/card_shape.dart';
import 'package:snippet/cards/card_style_spec.dart';
import 'package:snippet/cards/festive_state.dart';
import 'package:snippet/cards/quote_card.dart';
import 'package:snippet/cards/snow_dust.dart';
import 'package:snippet/cards/verse_scale.dart';
import 'package:snippet/core/app_theme.dart';
import 'package:snippet/features/home/falling_snow.dart';
import 'package:snippet/features/shell/shell_controller.dart';
import 'package:snippet/features/shell/snippet_nav_bar.dart';
import 'package:snippet/widgets/cobalt_header.dart';

void main() {
  tearDown(() {
    FestiveState.reset();
    CardMeasure.clear();
    VerseScales.resetLayoutLimits();
  });

  const shortVerse = CardContent(
    text: 'Glory to God in the highest.',
    reference: 'Luke 2:14',
    translation: 'KJV',
  );

  Future<void> pumpCard(WidgetTester tester, Widget card) {
    return tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: SizedBox(width: 320, height: 320, child: card)),
      ),
    );
  }

  testWidgets('falling snow lets taps through and rests when asked', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Center(
                child: TextButton(
                  onPressed: () => taps++,
                  child: const Text('verse'),
                ),
              ),
              const Positioned.fill(child: FallingSnow()),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    final layer = tester.widget<IgnorePointer>(
      find.descendant(
        of: find.byType(FallingSnow),
        matching: find.byType(IgnorePointer),
      ),
    );
    expect(layer.ignoring, isTrue);
    await tester.tap(find.text('verse'));
    expect(taps, 1);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: FallingSnow(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: FallingSnow())),
    );
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, greaterThan(0));
  });

  testWidgets(
    'snow dust sits on quill and psalter only while the season fits',
    (tester) async {
      final quill = CardCatalog.byId('quill');
      await pumpCard(
        tester,
        QuoteCard(
          content: shortVerse,
          style: quill,
          variant: quill.variants.first,
          shape: CardShape.feed,
        ),
      );
      expect(find.byType(SnowDust), findsNothing);

      FestiveState.install(
        (parseFestive(seasonalFestiveJson) as FestiveReady).spec,
        DateTime(2026, 12, 25),
      );
      await pumpCard(
        tester,
        QuoteCard(
          content: shortVerse,
          style: quill,
          variant: quill.variants.first,
          shape: CardShape.feed,
        ),
      );
      expect(find.byType(SnowDust), findsOneWidget);

      const psalter = CardStyleSpec(
        id: 'psalter',
        name: 'Psalter',
        tags: {StyleTag.classic},
        variants: [
          CardVariant(
            id: 'holly',
            name: 'Holly',
            swatch: Color(0xFF1B3A2F),
            palette: CardPalette(
              background: Color(0xFF1B3A2F),
              ink: Color(0xFFF3EBDA),
              accent: Color(0xFFD4A84B),
            ),
          ),
        ],
        builder: _plain,
      );
      await pumpCard(
        tester,
        QuoteCard(
          content: shortVerse,
          style: psalter,
          variant: psalter.variants.first,
          shape: CardShape.feed,
        ),
      );
      expect(find.byType(SnowDust), findsOneWidget);

      final vigil = CardCatalog.byId('vigil');
      await pumpCard(
        tester,
        QuoteCard(
          content: shortVerse,
          style: vigil,
          variant: vigil.variants.first,
          shape: CardShape.feed,
        ),
      );
      expect(find.byType(SnowDust), findsNothing);

      final crowded = CardContent(
        text: List.filled(80, 'peace on earth and goodwill').join(' '),
        reference: 'Luke 2:14',
        translation: 'KJV',
      );
      await pumpCard(
        tester,
        QuoteCard(
          content: crowded,
          style: quill,
          variant: quill.variants.first,
          shape: CardShape.feed,
        ),
      );
      expect(find.byType(SnowDust), findsNothing);
    },
  );

  testWidgets('the season paints an evergreen header and nav pill', (
    tester,
  ) async {
    final document = (parseTheme(seasonalAppThemeJson) as ThemeReady).document;
    Future<void> pump(DateTime day) {
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forColors(document.colorsOn(day)),
          home: Scaffold(
            body: Column(
              children: [
                const CobaltHeader(child: SizedBox(height: 40)),
                SnippetNavBar(tab: ShellTab.home, onTab: (_) {}),
              ],
            ),
          ),
        ),
      );
    }

    await pump(DateTime(2026, 12, 25));
    final header = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(CobaltHeader),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(header.color, const Color(0xFF1F5C45));
    final pill = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(const Key('nav-home')),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect((pill.decoration as ShapeDecoration).color, const Color(0xFF1F5C45));

    await pump(DateTime(2026, 12, 6));
    await tester.pumpAndSettle();
    final plain = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(CobaltHeader),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(plain.color, const Color(0xFF2433D6));
    final gold = tester.widget<AnimatedContainer>(
      find.descendant(
        of: find.byKey(const Key('nav-home')),
        matching: find.byType(AnimatedContainer),
      ),
    );
    expect((gold.decoration as ShapeDecoration).color, const Color(0xFFD9F75B));
  });
}

Widget _plain(CardContent content, CardPalette palette, CardShape shape) {
  return ColoredBox(color: palette.background);
}
