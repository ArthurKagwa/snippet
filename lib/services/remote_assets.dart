import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show instantiateImageCodec;

import 'package:rc_contract/rc_contract.dart';

import '../data/json_store.dart';
import 'content_config_service.dart';
import 'logo_client.dart';

/// The chrome to paint: null colours mean the built-in theme, null bytes
/// mean the drawn wordmark.
class ChromeSnapshot {
  const ChromeSnapshot({this.colors, this.logo, this.frost = false});

  final ThemeColors? colors;
  final Uint8List? logo;

  /// Draw the bundled frosted wordmark. A hosted [logo] still wins.
  final bool frost;
}

/// Resolves theme and logo, remembering the last good value of each.
class RemoteAssets {
  RemoteAssets(
    this._store, {
    LogoClient? logos,
    DateTime Function()? now,
    Future<bool> Function(Uint8List bytes)? decodes,
  }) : _logos = logos ?? HttpLogoClient(),
       _now = now ?? DateTime.now,
       _decodes = decodes ?? _imageDecodes;

  static const _themeDoc = 'remote_theme';
  static const _logoDoc = 'remote_logo';

  final JsonStore _store;
  final LogoClient _logos;
  final DateTime Function() _now;
  final Future<bool> Function(Uint8List bytes) _decodes;

  Future<ChromeSnapshot> resolve(ContentConfig config) async {
    return ChromeSnapshot(
      colors: await _theme(config.theme),
      logo: await _logo(config.logo),
      frost: _frost(config.logo),
    );
  }

  Future<ThemeColors?> _theme(ThemeParse parse) async {
    switch (parse) {
      case ThemeAbsent():
        await _store.delete(_themeDoc);
        return null;
      case ThemeInvalid():
        final cached = await _readRaw(_themeDoc);
        if (cached == null) return null;
        final again = parseTheme(cached);
        if (again is! ThemeReady) return null;
        return again.document.colorsOn(_now());
      case ThemeReady(:final document):
        await _store.write(_themeDoc, {'raw': document.raw});
        return document.colorsOn(_now());
    }
  }

  Future<Uint8List?> _logo(LogoParse parse) async {
    switch (parse) {
      case LogoAbsent():
        await _store.delete(_logoDoc);
        return null;
      case LogoInvalid():
        return _cachedLogo(requireUrl: null);
      case LogoReady(:final spec):
        if (!spec.activeOn(_now())) return null;
        final url = spec.url;
        if (url == null) return null;
        final downloaded = await _logos.fetch(url);
        if (downloaded != null &&
            validateLogoBytes(
                  contentType: downloaded.contentType,
                  bytes: downloaded.bytes,
                ) ==
                null &&
            await _decodes(downloaded.bytes)) {
          await _store.write(_logoDoc, {
            'url': url.toString(),
            'start': spec.start == null ? null : formatIsoDate(spec.start!),
            'end': spec.end == null ? null : formatIsoDate(spec.end!),
            'contentType': downloaded.contentType,
            'bytes': base64Encode(downloaded.bytes),
          });
          return downloaded.bytes;
        }
        return _cachedLogo(requireUrl: url.toString());
    }
  }

  /// True when the bundled frost drawing should replace the plain wordmark.
  bool _frost(LogoParse parse) {
    if (parse is! LogoReady) return false;
    final spec = parse.spec;
    if (spec.mark != frostMark || spec.url != null) return false;
    return spec.activeOn(_now());
  }

  Future<Uint8List?> _cachedLogo({required String? requireUrl}) async {
    final raw = await _store.read(_logoDoc);
    if (raw is! Map) return null;
    final url = raw['url'];
    final encoded = raw['bytes'];
    final type = raw['contentType'];
    if (url is! String || encoded is! String || type is! String) return null;
    if (requireUrl != null && url != requireUrl) return null;
    final start = raw['start'] is String
        ? parseIsoDate(raw['start'] as String)
        : null;
    final end = raw['end'] is String
        ? parseIsoDate(raw['end'] as String)
        : null;
    if (start != null && end != null && !dateInRange(_now(), start, end)) {
      return null;
    }
    final bytes = base64Decode(encoded);
    if (validateLogoBytes(contentType: type, bytes: bytes) != null) return null;
    if (!await _decodes(bytes)) return null;
    return bytes;
  }

  Future<String?> _readRaw(String name) async {
    final raw = await _store.read(name);
    if (raw is! Map) return null;
    final value = raw['raw'];
    return value is String ? value : null;
  }
}

Future<bool> _imageDecodes(Uint8List bytes) async {
  try {
    final codec = await instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final ok =
        image.width >= 1 &&
        image.height >= 1 &&
        image.width <= logoMaxEdge &&
        image.height <= logoMaxEdge;
    image.dispose();
    codec.dispose();
    return ok;
  } catch (_) {
    return false;
  }
}
