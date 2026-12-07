import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snippet/cards/card_style_overrides.dart';
import 'package:snippet/services/content_config_service.dart';
import 'package:snippet/services/firebase_content_config_service.dart';

/// Advent 2026 through Epiphany. The announcement is a plain string, so it
/// has no end date of its own: clear it on 7 January 2027.
const _seasonStart = '2026-12-07';
const _seasonEnd = '2027-01-06';

const _wanted = [
  'ISA 9:6',
  'ISA 7:14',
  'MIC 5:2',
  'LUK 2:10-11',
  'LUK 2:14',
  'MAT 1:23',
  'JOH 1:14',
  'LAM 3:22-23',
];

void main() {
  final template = jsonDecode(
    File('remoteconfig.template.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  String text(String key) =>
      (template['parameters'] as Map)[key]['defaultValue']['value'] as String;

  test('every Remote Config description stays under 256 characters', () {
    final parameters = template['parameters'] as Map;
    for (final entry in parameters.entries) {
      final description = (entry.value as Map)['description'] as String? ?? '';
      expect(description.length, lessThan(256), reason: entry.key);
    }
  });

  test('the season calendar parses and every reference is in KJV and WEB', () {
    final calendar = jsonDecode(text('verse_calendar')) as Map<String, dynamic>;
    final featured = (jsonDecode(text('featured_verses')) as List)
        .cast<String>();
    final parsed = parseRemoteContent(
      verseCalendarJson: text('verse_calendar'),
      fallbackVerse: text('fallback_verse'),
      announcement: text('announcement'),
    );
    expect(parsed.verseCalendar.keys, calendar.keys);
    expect(parsed.announcement, text('announcement').trim());
    expect(parsed.fallbackVerse.ref, text('fallback_verse'));
    expect(text('share_caption'), defaultShareCaption);

    final refs = <String>{
      ...calendar.values.cast<String>(),
      ...featured,
      text('fallback_verse'),
    };
    final books = {
      for (final id in ['kjv', 'web']) id: _books(id),
    };
    for (final ref in refs) {
      final verse = FeaturedVerse.tryParse(ref);
      expect(verse, isNotNull, reason: ref);
      expect(verse!.ref, ref);
      for (final id in books.keys) {
        final passage = _passage(books[id]!, verse);
        expect(passage, isNotNull, reason: '$id $ref');
        expect(passage!.trim(), isNotEmpty, reason: '$id $ref');
      }
    }

    final season = <String, String>{
      for (final entry in calendar.entries)
        if (entry.key.compareTo(_seasonStart) >= 0 &&
            entry.key.compareTo(_seasonEnd) <= 0)
          entry.key: entry.value as String,
    };
    expect(season.length, 31);
    expect(season.keys.first, _seasonStart);
    expect(season.keys.last, _seasonEnd);
    var day = DateTime(2026, 12, 7);
    for (final key in season.keys) {
      final month = day.month.toString().padLeft(2, '0');
      final date = day.day.toString().padLeft(2, '0');
      expect(key, '${day.year}-$month-$date');
      day = day.add(const Duration(days: 1));
    }
    expect(season.values.toSet(), containsAll(_wanted));
    expect(featured, containsAll(_wanted));
    expect(text('announcement'), contains('6 January'));
    expect(text('announcement').toUpperCase(), isNot(contains('NIV')));
    expect(text('announcement').toUpperCase(), isNot(contains('ESV')));
    expect(text('announcement').toUpperCase(), isNot(contains('NLT')));
  });

  test(
    'seasonal colourways are appended and the marker layouts still differ',
    () {
      final cardStyles = (template['parameters'] as Map)['card_styles'] as Map;
      final values = <String, String>{
        'default': (cardStyles['defaultValue'] as Map)['value'] as String,
        for (final entry in (cardStyles['conditionalValues'] as Map).entries)
          entry.key as String: (entry.value as Map)['value'] as String,
      };
      expect(values['marker_text_android'], values['marker_text_ios']);
      expect(
        '"highlight":'.allMatches(values['default']!).length,
        lessThan(
          '"highlight":'.allMatches(values['marker_text_android']!).length,
        ),
      );
      for (final raw in values.values) {
        final styles = CardStyleOverrides.parse(raw);
        expect(styles.order, ['marquee', 'highlight', 'psalter']);
        expect(
          {
            for (final entry in styles.styles.entries)
              entry.key: [
                for (final variant in entry.value.variants) variant.id,
              ],
          },
          {
            'psalter': ['lapis', 'night', 'vellum', 'holly', 'starlight'],
            'marquee': ['tomato', 'lime', 'cranberry'],
            'highlight': ['nocturne', 'blush', 'sage', 'butter', 'ivy'],
          },
        );
        expect(raw, contains('"minFontSize": 12'));
        expect(raw, contains('"minLineHeight"'));
      }
    },
  );
}

Map<String, dynamic> _books(String id) {
  final json = jsonDecode(
    File('assets/bibles/$id.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final book in (json['books'] as List).cast<Map<String, dynamic>>())
      book['id'] as String: book,
  };
}

String? _passage(Map<String, dynamic> books, FeaturedVerse verse) {
  final book = books[verse.bookId];
  if (book is! Map) return null;
  final chapters = book['chapters'];
  if (chapters is! List ||
      verse.chapter < 1 ||
      verse.chapter > chapters.length) {
    return null;
  }
  final verses = chapters[verse.chapter - 1];
  if (verses is! List) return null;
  final end = verse.endVerse ?? verse.startVerse;
  if (verse.startVerse < 1 || end > verses.length) return null;
  return verses.sublist(verse.startVerse - 1, end).join(' ');
}
