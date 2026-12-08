import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rc_contract/rc_contract.dart';
import 'package:snippet/cards/snippet_mark.dart';
import 'package:snippet/core/app_theme.dart';
import 'package:snippet/features/chrome/app_logo_scope.dart';
import 'package:snippet/services/firebase_content_config_service.dart';
import 'package:snippet/services/remote_assets.dart';
import 'package:snippet/data/json_store.dart';
import 'package:snippet/widgets/festive_wordmark.dart';
import 'package:snippet/widgets/snippet_wordmark.dart';

void main() {
  test('frost is on only inside the published window', () async {
    Future<ChromeSnapshot> at(DateTime day) {
      return RemoteAssets(MemoryJsonStore(), now: () => day).resolve(
        parseRemoteContent(
          verseCalendarJson: '{}',
          announcement: '',
          appLogoJson: seasonalAppLogoJson,
        ),
      );
    }

    final season = await at(DateTime(2026, 12, 25));
    expect(season.frost, isTrue);
    expect(season.logo, isNull);
    final after = await at(DateTime(2027, 1, 7));
    expect(after.frost, isFalse);
    expect(after.logo, isNull);
  });

  testWidgets('the header draws frost only while the mark is on', (
    tester,
  ) async {
    Future<void> pump(bool frost) {
      final colors = (parseTheme(seasonalAppThemeJson) as ThemeReady).document
          .colorsOn(DateTime(2026, 12, 25));
      return tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.forColors(colors),
          home: AppLogoScope(
            bytes: null,
            frost: frost,
            child: const Scaffold(body: Center(child: SnippetWordmark())),
          ),
        ),
      );
    }

    await pump(true);
    expect(find.byType(FestiveWordmark), findsOneWidget);
    expect(find.byKey(const Key('festive-wordmark')), findsOneWidget);
    expect(find.text('snippet'), findsOneWidget);

    await pump(false);
    expect(find.byType(FestiveWordmark), findsNothing);
    expect(find.text('snippet'), findsOneWidget);
  });

  testWidgets('the watermark keeps a small cap and stays the wordmark', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: AppLogoScope(
          bytes: null,
          frost: true,
          child: Center(child: SnippetMark(color: Color(0xFF241C14), size: 28)),
        ),
      ),
    );
    expect(find.byKey(const Key('mark-frost')), findsOneWidget);
    expect(find.text('snippet'), findsOneWidget);
  });
}
