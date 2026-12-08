import 'dart:convert';
import 'dart:io';

import 'package:rc_contract/rc_contract.dart';
import 'package:test/test.dart';

void main() {
  test('descriptions stay under 256 characters', () {
    for (final entry in parameterDescriptions.entries) {
      expect(entry.value.length, lessThan(256), reason: entry.key);
    }
  });

  test('verse references match the app format', () {
    expect(VerseRef.tryParse(' psa 46:10 ')!.ref, 'PSA 46:10');
    expect(VerseRef.tryParse('lam 3:22-23')!.ref, 'LAM 3:22-23');
    expect(VerseRef.tryParse('PSA 46:10-9'), isNull);
    expect(formatIsoDate(DateTime(2026, 12, 7, 23)), '2026-12-07');
    expect(parseIsoDate('2026-13-01'), isNull);
    expect(
      dateInRange(
        DateTime(2027, 1, 6),
        DateTime(2026, 12, 7),
        DateTime(2027, 1, 7),
      ),
      isTrue,
    );
    expect(
      dateInRange(
        DateTime(2027, 1, 7),
        DateTime(2026, 12, 7),
        DateTime(2027, 1, 7),
      ),
      isFalse,
    );
  });

  test('theme accepts the season and rejects weak contrast', () {
    final parsed = parseTheme(seasonalAppThemeJson);
    expect(parsed, isA<ThemeReady>());
    final document = (parsed as ThemeReady).document;
    expect(document.colorsOn(DateTime(2026, 12, 6)).matchesBuiltin, isTrue);
    final season = document.colorsOn(DateTime(2026, 12, 25));
    expect(season.primary, 0x8F1D2C);
    expect(season.accent, 0xE4C36A);
    expect(season.secondary, 0x1F5C45);
    expect(season.onSecondary, 0xFFF8F2);
    expect(
      contrastRatio(season.secondary!, season.onSecondary!),
      greaterThanOrEqualTo(4.5),
    );
    expect(document.colorsOn(DateTime(2026, 12, 6)).secondary, isNull);
    expect(document.colorsOn(DateTime(2027, 1, 7)).matchesBuiltin, isTrue);
    expect(parseTheme(''), isA<ThemeAbsent>());
    expect(parseTheme('{}'), isA<ThemeAbsent>());
    expect(parseTheme('nope'), isA<ThemeInvalid>());
    expect(
      parseTheme(
        '{"primary":"#FFFFFF","accent":"#FFFFFF","background":"#FFFFFF","surface":"#FFFFFF"}',
      ),
      isA<ThemeInvalid>(),
    );
    expect(validateParameter('app_theme', '{}'), isNull);
    expect(validateParameter('app_theme', seasonalAppThemeJson), isNull);
    final withoutSecondary = parseTheme(
      '{"primary":"#2433D6","accent":"#D9F75B","background":"#0B0B0D","surface":"#1A1A1F","garland":"#1F5C45"}',
    );
    expect(withoutSecondary, isA<ThemeReady>());
    expect((withoutSecondary as ThemeReady).document.base.secondary, isNull);
    expect(
      parseTheme(
        '{"primary":"#2433D6","accent":"#D9F75B","background":"#0B0B0D","surface":"#1A1A1F","secondary":"#888888","onSecondary":"#808080"}',
      ),
      isA<ThemeInvalid>(),
    );
  });

  test('logo urls are allowlisted and images are checked', () {
    expect(parseLogo(''), isA<LogoAbsent>());
    expect(parseLogo('{}'), isA<LogoAbsent>());
    final good = parseLogo(
      '{"url":"https://firebasestorage.googleapis.com/v0/b/snippet.appspot.com/o/mark.png?alt=media","start":"2026-12-07","end":"2027-01-07"}',
    );
    expect(good, isA<LogoReady>());
    final spec = (good as LogoReady).spec;
    expect(spec.activeOn(DateTime(2026, 12, 25)), isTrue);
    expect(spec.activeOn(DateTime(2027, 1, 7)), isFalse);
    expect(
      parseLogo(
        '{"url":"http://firebasestorage.googleapis.com/v0/b/a/o/m.png"}',
      ),
      isA<LogoInvalid>(),
    );
    expect(
      parseLogo('{"url":"https://evil.example/mark.png"}'),
      isA<LogoInvalid>(),
    );
    expect(
      parseLogo(
        '{"url":"https://user:pass@storage.googleapis.com/bucket/m.png"}',
      ),
      isA<LogoInvalid>(),
    );
    final png = [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
      0, 0, 0, 0,
    ];
    expect(validateLogoBytes(contentType: 'image/png', bytes: png), isNull);
    expect(validateLogoBytes(contentType: 'image/jpeg', bytes: png), isNotNull);
    expect(
      validateLogoBytes(
        contentType: 'image/png',
        bytes: List.filled(logoMaxBytes + 1, 0),
      ),
      isNotNull,
    );
    expect(validateParameter('app_logo', '{}'), isNull);
    final frost = parseLogo(seasonalAppLogoJson);
    expect(frost, isA<LogoReady>());
    final bundled = (frost as LogoReady).spec;
    expect(bundled.mark, frostMark);
    expect(bundled.url, isNull);
    expect(bundled.activeOn(DateTime(2026, 12, 25)), isTrue);
    expect(bundled.activeOn(DateTime(2026, 12, 6)), isFalse);
    expect(bundled.activeOn(DateTime(2027, 1, 7)), isFalse);
    expect(parseLogo('{"mark":"tinsel"}'), isA<LogoInvalid>());
    expect(validateParameter('app_logo', seasonalAppLogoJson), isNull);
  });

  test('festive ornaments are per style and stop after the end date', () {
    final parsed = parseFestive(seasonalFestiveJson);
    expect(parsed, isA<FestiveReady>());
    final spec = (parsed as FestiveReady).spec;
    expect(spec.kindFor('vigil', DateTime(2026, 12, 25)), OrnamentKind.star);
    expect(spec.kindFor('dawn', DateTime(2026, 12, 25)), OrnamentKind.holly);
    expect(
      spec.kindFor('quill', DateTime(2026, 12, 25)),
      OrnamentKind.snowflake,
    );
    expect(spec.kindFor('jotter', DateTime(2026, 12, 25)), isNull);
    expect(spec.kindFor('vigil', DateTime(2026, 12, 6)), isNull);
    expect(spec.kindFor('vigil', DateTime(2027, 1, 7)), isNull);
    expect(spec.activeOn(DateTime(2026, 12, 25)), isTrue);
    expect(spec.activeOn(DateTime(2026, 12, 6)), isFalse);
    expect(spec.activeOn(DateTime(2027, 1, 7)), isFalse);
    expect(parseFestive(''), isA<FestiveAbsent>());
    expect(
      parseFestive('{"enabled":true,"styles":{"vigil":"tinsel"}}'),
      isA<FestiveInvalid>(),
    );
    expect(validateParameter('festive', seasonalFestiveJson), isNull);
  });

  test('the published card styles parse and a bad node is rejected', () {
    final template = jsonDecode(
      File('../../remoteconfig.template.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final cardStyles = template['parameters']['card_styles'] as Map;
    for (final holder in [
      cardStyles['defaultValue'],
      ...(cardStyles['conditionalValues'] as Map).values,
    ]) {
      final raw = (holder as Map)['value'] as String;
      expect(validateCardStyles(jsonDecode(raw)), isNull);
      expect(validateParameter('card_styles', raw), isNull);
    }
    expect(
      validateCardStyles({
        'styles': {
          'x': {
            'layout': {'type': 'sparkle'},
          },
        },
      }),
      isNotNull,
    );
    expect(
      validateCardStyles({
        'styles': {
          'x': {
            'layout': {'type': 'text', 'fit': true},
          },
        },
      }),
      isNotNull,
    );
  });

  test('a patch changes only named keys and keeps the etag contract data', () {
    final template = {
      'conditions': [
        {'name': 'marker_text_android'},
      ],
      'parameters': {
        'announcement': {
          'defaultValue': {'value': 'old'},
          'valueType': 'STRING',
        },
        'min_android_build': {
          'defaultValue': {'value': '14'},
          'valueType': 'STRING',
        },
        'verse_calendar': {
          'defaultValue': {'value': '{}'},
          'valueType': 'JSON',
        },
      },
    };
    expect(
      patchTemplate(template, {'min_android_build': '15'}),
      isA<PatchRejected>(),
    );
    expect(
      patchTemplate(template, {
        'verse_calendar': {'2026-13-01': 'JOH 3:16'},
      }),
      isA<PatchRejected>(),
    );
    final patched = patchTemplate(template, {
      'announcement': 'Peace to you this Christmas.',
      'verse_calendar': {'2026-12-25': 'LUK 2:10-11'},
    });
    expect(patched, isA<PatchReady>());
    final ready = patched as PatchReady;
    final parameters = ready.template['parameters'] as Map;
    expect((parameters['announcement'] as Map)['defaultValue'], {
      'value': 'Peace to you this Christmas.',
    });
    expect((parameters['min_android_build'] as Map)['defaultValue'], {
      'value': '14',
    });
    expect(ready.diff.keys, containsAll(['announcement', 'verse_calendar']));
    expect(template['parameters'], isNot(same(parameters)));
    final again = patchTemplate(ready.template, {
      'announcement': 'Peace to you this Christmas.',
    });
    expect((again as PatchReady).unchanged, isTrue);
  });
}
