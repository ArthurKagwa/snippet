import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rc_contract/rc_contract.dart';
import 'package:snippet/data/json_store.dart';
import 'package:snippet/services/firebase_content_config_service.dart';
import 'package:snippet/services/logo_client.dart';
import 'package:snippet/services/remote_assets.dart';

void main() {
  const png = [
    0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, //
    0, 0, 0, 0,
  ];

  test('the template theme, logo, and ornaments match the app defaults', () {
    final template = jsonDecode(
      File('remoteconfig.template.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    String text(String key) =>
        template['parameters'][key]['defaultValue']['value'] as String;
    String description(String key) =>
        template['parameters'][key]['description'] as String;
    expect(text('app_theme'), seasonalAppThemeJson);
    expect(text('app_logo'), seasonalAppLogoJson);
    expect(text('festive'), seasonalFestiveJson);
    expect(description('app_theme'), parameterDescriptions['app_theme']);
    expect(description('app_logo'), parameterDescriptions['app_logo']);
    expect(description('festive'), parameterDescriptions['festive']);
    for (final key in parameterDescriptions.keys) {
      expect(description(key).length, lessThan(256), reason: key);
    }
  });

  test('a bad theme keeps the last good one, and empty clears it', () async {
    final assets = RemoteAssets(
      MemoryJsonStore(),
      now: () => DateTime(2026, 12, 25),
      decodes: (_) async => true,
    );
    final good = await assets.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appThemeJson: seasonalAppThemeJson,
      ),
    );
    expect(good.colors!.primary, 0x8F1D2C);

    final kept = await assets.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appThemeJson: '{"primary":"#FFFFFF","accent":"#FFFFFF","background":"#FFFFFF","surface":"#FFFFFF"}',
      ),
    );
    expect(kept.colors!.primary, 0x8F1D2C);

    final outside = await assets.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appThemeJson: seasonalAppThemeJson,
      ),
    );
    expect(outside.colors, isNotNull);

    final cleared = await assets.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appThemeJson: '',
      ),
    );
    expect(cleared.colors, isNull);

    final stillGone = await assets.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appThemeJson: 'not json',
      ),
    );
    expect(stillGone.colors, isNull);
  });

  test('theme outside the season is the built-in palette', () async {
    final assets = RemoteAssets(
      MemoryJsonStore(),
      now: () => DateTime(2027, 1, 7),
      decodes: (_) async => true,
    );
    final snapshot = await assets.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appThemeJson: seasonalAppThemeJson,
      ),
    );
    expect(snapshot.colors!.matchesBuiltin, isTrue);
  });

  test('a bad logo falls back to the cached image, then to none', () async {
    final store = MemoryJsonStore();
    final client = _LogoClient(png);
    final inSeason = RemoteAssets(
      store,
      logos: client,
      now: () => DateTime(2026, 12, 25),
      decodes: (_) async => true,
    );
    const url =
        'https://firebasestorage.googleapis.com/v0/b/snippet.appspot.com/o/mark.png?alt=media';
    final logoJson = '{"url":"$url","start":"2026-12-07","end":"2027-01-07"}';
    final first = await inSeason.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appLogoJson: logoJson,
      ),
    );
    expect(first.logo, png);
    expect(client.fetches, 1);

    client.fail = true;
    final cached = await inSeason.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appLogoJson: '{"url":"https://evil.example/mark.png"}',
      ),
    );
    expect(cached.logo, png);

    final after = RemoteAssets(
      store,
      logos: client,
      now: () => DateTime(2027, 1, 7),
      decodes: (_) async => true,
    );
    final quiet = await after.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appLogoJson: logoJson,
      ),
    );
    expect(quiet.logo, isNull);
    expect(quiet.frost, isFalse);

    final cleared = await inSeason.resolve(
      parseRemoteContent(
        verseCalendarJson: '{}',
        announcement: '',
        appLogoJson: '',
      ),
    );
    expect(cleared.logo, isNull);
  });

  test('parseRemoteContent reads the new keys', () {
    final config = parseRemoteContent(
      verseCalendarJson: '{}',
      announcement: '',
      appThemeJson: seasonalAppThemeJson,
      appLogoJson: seasonalAppLogoJson,
      festiveJson: seasonalFestiveJson,
    );
    expect(config.theme, isA<ThemeReady>());
    expect(config.logo, isA<LogoReady>());
    expect((config.logo as LogoReady).spec.mark, frostMark);
    expect(config.festive, isA<FestiveReady>());
    expect(
      (config.festive as FestiveReady).spec.kindFor(
        'vigil',
        DateTime(2026, 12, 25),
      ),
      OrnamentKind.star,
    );
    expect(FirebaseContentConfigService.appThemeKey, 'app_theme');
  });
}

class _LogoClient implements LogoClient {
  _LogoClient(this.bytes);

  final List<int> bytes;
  int fetches = 0;
  bool fail = false;

  @override
  Future<LogoDownload?> fetch(Uri url) async {
    fetches++;
    if (fail) return null;
    return LogoDownload(
      contentType: 'image/png',
      bytes: Uint8List.fromList(bytes),
    );
  }
}
