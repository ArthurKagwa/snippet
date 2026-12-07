import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rc_contract/rc_contract.dart';
import 'package:snippet/cards/card_catalog.dart';
import 'package:snippet/cards/card_content.dart';
import 'package:snippet/cards/card_measure.dart';
import 'package:snippet/cards/card_shape.dart';
import 'package:snippet/cards/festive_ornament.dart';
import 'package:snippet/cards/festive_state.dart';
import 'package:snippet/cards/fleuron.dart';
import 'package:snippet/cards/styles/dawn_card.dart';
import 'package:snippet/cards/styles/vigil_card.dart';
import 'package:snippet/cards/verse_scale.dart';

void main() {
  tearDown(() {
    FestiveState.reset();
    CardMeasure.clear();
    VerseScales.resetLayoutLimits();
  });

  const content = CardContent(
    text: 'Glory to God in the highest.',
    reference: 'Luke 2:14',
    translation: 'KJV',
  );

  Future<void> pump(WidgetTester tester, Widget card) {
    return tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox(
            width: CardShape.designWidth,
            height: CardShape.story.designHeight,
            child: card,
          ),
        ),
      ),
    );
  }

  testWidgets('vigil keeps its fleuron until the season turns the star on', (
    tester,
  ) async {
    final loose = VerseScales.of('vigil').at(0);
    final palette = CardCatalog.byId('vigil').variants.first.palette;
    await pump(
      tester,
      VigilCard(
        content: content,
        palette: palette,
        shape: CardShape.story,
        reading: loose,
      ),
    );
    expect(find.byType(Fleuron), findsOneWidget);
    expect(find.byType(FestiveOrnament), findsNothing);

    FestiveState.install(
      (parseFestive(seasonalFestiveJson) as FestiveReady).spec,
      DateTime(2026, 12, 25),
    );
    await pump(
      tester,
      VigilCard(
        content: content,
        palette: palette,
        shape: CardShape.story,
        reading: loose,
      ),
    );
    expect(find.byType(Fleuron), findsNothing);
    expect(find.byType(FestiveOrnament), findsOneWidget);
  });

  testWidgets('a tight reading drops the ornament on vigil and dawn', (
    tester,
  ) async {
    FestiveState.install(
      (parseFestive(seasonalFestiveJson) as FestiveReady).spec,
      DateTime(2026, 12, 25),
    );
    final vigil = CardCatalog.byId('vigil');
    await pump(
      tester,
      VigilCard(
        content: content,
        palette: vigil.variants.first.palette,
        shape: CardShape.feed,
        reading: VerseScales.of('vigil').at(1),
      ),
    );
    expect(find.byType(FestiveOrnament), findsNothing);
    expect(find.byType(Fleuron), findsNothing);

    final dawn = CardCatalog.byId('dawn');
    await pump(
      tester,
      DawnCard(
        content: content,
        palette: dawn.variants.first.palette,
        shape: CardShape.feed,
        reading: VerseScales.of('dawn').at(1),
      ),
    );
    expect(find.byType(FestiveOrnament), findsNothing);

    await pump(
      tester,
      DawnCard(
        content: content,
        palette: dawn.variants.first.palette,
        shape: CardShape.story,
        reading: VerseScales.of('dawn').at(0),
      ),
    );
    expect(find.byType(FestiveOrnament), findsOneWidget);
  });

  test('quill and jotter fit a long verse in every export shape', () {
    final text = List.filled(80, 'beloved').join(' ');
    final content = CardContent(
      text: text,
      reference: 'John 3:16',
      translation: 'KJV',
    );
    for (final id in ['quill', 'jotter']) {
      final shapes = [
        for (final shape in VerseScales.exportShapes(
          CardCatalog.byId(id),
          content,
        ))
          shape.name,
      ];
      expect(shapes, ['feed', 'portrait', 'story'], reason: id);
    }
  });
}
