import 'dart:convert';

import 'contrast.dart';
import 'iso_date.dart';

/// Built-in dialog paper. Accent text is also painted on it, so [onAccent]
/// has to stay readable there as well as on [ThemeColors.accent].
const dialogPaper = 0xF1EEE8;

/// One set of chrome colours. Values are opaque `0xRRGGBB`.
class ThemeColors {
  const ThemeColors({
    required this.primary,
    required this.accent,
    required this.background,
    required this.surface,
    required this.onPrimary,
    required this.onAccent,
    required this.onBackground,
    required this.onSurface,
    this.secondary,
    this.onSecondary,
  });

  final int primary;
  final int accent;
  final int background;
  final int surface;
  final int onPrimary;
  final int onAccent;
  final int onBackground;
  final int onSurface;

  /// Optional evergreen (or other) fill. Older apps ignore it.
  final int? secondary;
  final int? onSecondary;

  /// The Cobalt swipe tokens, so an unchanged remote theme paints nothing new.
  bool get matchesBuiltin =>
      secondary == null &&
      onSecondary == null &&
      primary == 0x2433D6 &&
      accent == 0xD9F75B &&
      background == 0x0B0B0D &&
      surface == 0x1A1A1F &&
      onPrimary == 0xF7F7FF &&
      onAccent == 0x10133F &&
      onBackground == 0xF7F7FF &&
      onSurface == 0xF7F7FF;

  @override
  bool operator ==(Object other) =>
      other is ThemeColors &&
      other.primary == primary &&
      other.accent == accent &&
      other.background == background &&
      other.surface == surface &&
      other.onPrimary == onPrimary &&
      other.onAccent == onAccent &&
      other.onBackground == onBackground &&
      other.onSurface == onSurface &&
      other.secondary == secondary &&
      other.onSecondary == onSecondary;

  @override
  int get hashCode => Object.hash(
    primary,
    accent,
    background,
    surface,
    onPrimary,
    onAccent,
    onBackground,
    onSurface,
    secondary,
    onSecondary,
  );
}

class ThemeDocument {
  const ThemeDocument({required this.base, this.seasonal, this.raw = ''});

  final ThemeColors base;
  final SeasonalTheme? seasonal;

  /// The JSON that parsed, kept so a later bad value can restore it.
  final String raw;

  ThemeColors colorsOn(DateTime day) {
    final season = seasonal;
    if (season == null || !dateInRange(day, season.start, season.end)) {
      return base;
    }
    return season.colors;
  }
}

class SeasonalTheme {
  const SeasonalTheme(this.colors, this.start, this.end);

  final ThemeColors colors;
  final DateTime start;
  final DateTime end;
}

sealed class ThemeParse {
  const ThemeParse();
}

class ThemeAbsent extends ThemeParse {
  const ThemeAbsent();
}

class ThemeInvalid extends ThemeParse {
  const ThemeInvalid(this.reason);

  final String reason;
}

class ThemeReady extends ThemeParse {
  const ThemeReady(this.document);

  final ThemeDocument document;
}

/// Empty or `{}` means the built-in theme. Anything else must name the four
/// fills and clear the contrast floors, or the whole value is rejected.
ThemeParse parseTheme(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed == '{}') return const ThemeAbsent();
  final Object? decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException {
    return const ThemeInvalid('theme is not JSON');
  }
  if (decoded is! Map) return const ThemeInvalid('theme must be an object');
  final base = _colors(decoded);
  if (base is String) return ThemeInvalid(base);
  final seasonal = decoded['seasonal'];
  if (seasonal == null) {
    return ThemeReady(ThemeDocument(base: base as ThemeColors, raw: trimmed));
  }
  if (seasonal is! Map) {
    return const ThemeInvalid('seasonal theme must be an object');
  }
  final start = seasonal['start'] is String
      ? parseIsoDate(seasonal['start'] as String)
      : null;
  final end = seasonal['end'] is String
      ? parseIsoDate(seasonal['end'] as String)
      : null;
  if (start == null || end == null || !start.isBefore(end)) {
    return const ThemeInvalid('seasonal start and end must be a real range');
  }
  final seasonColors = _colors(seasonal);
  if (seasonColors is String) return ThemeInvalid(seasonColors);
  return ThemeReady(
    ThemeDocument(
      base: base as ThemeColors,
      raw: trimmed,
      seasonal: SeasonalTheme(seasonColors as ThemeColors, start, end),
    ),
  );
}

/// A colour set, or an error string.
Object _colors(Map json) {
  const fills = ['primary', 'accent', 'background', 'surface'];
  final rgb = <String, int>{};
  for (final key in fills) {
    final color = parseRgb(json[key]);
    if (color == null) return '$key must be #RRGGBB';
    rgb[key] = color;
  }
  final on = <String, int>{};
  for (final key in fills) {
    final explicit = json['on${_capital(key)}'];
    if (explicit == null) {
      final chosen = _readableText(rgb[key]!);
      if (chosen == null) return '$key does not contrast with black or white';
      on[key] = chosen;
      continue;
    }
    final color = parseRgb(explicit);
    if (color == null) return 'on${_capital(key)} must be #RRGGBB';
    if (contrastRatio(rgb[key]!, color) < minContrast) {
      return 'on${_capital(key)} contrasts poorly with $key';
    }
    on[key] = color;
  }
  int? secondary;
  int? onSecondary;
  if (json.containsKey('secondary')) {
    final fill = parseRgb(json['secondary']);
    if (fill == null) return 'secondary must be #RRGGBB';
    final explicit = json['onSecondary'];
    if (explicit == null) {
      final chosen = _readableText(fill);
      if (chosen == null)
        return 'secondary does not contrast with black or white';
      onSecondary = chosen;
    } else {
      final ink = parseRgb(explicit);
      if (ink == null) return 'onSecondary must be #RRGGBB';
      if (contrastRatio(fill, ink) < minContrast) {
        return 'onSecondary contrasts poorly with secondary';
      }
      onSecondary = ink;
    }
    secondary = fill;
  }
  final colors = ThemeColors(
    primary: rgb['primary']!,
    accent: rgb['accent']!,
    background: rgb['background']!,
    surface: rgb['surface']!,
    onPrimary: on['primary']!,
    onAccent: on['accent']!,
    onBackground: on['background']!,
    onSurface: on['surface']!,
    secondary: secondary,
    onSecondary: onSecondary,
  );
  final problem = _chrome(colors);
  if (problem != null) return problem;
  return colors;
}

String _capital(String key) => '${key[0].toUpperCase()}${key.substring(1)}';

int? _readableText(int fill) {
  const light = 0xF7F7FF;
  const dark = 0x10133F;
  final lightRatio = contrastRatio(fill, light);
  final darkRatio = contrastRatio(fill, dark);
  if (lightRatio >= minContrast && lightRatio >= darkRatio) return light;
  if (darkRatio >= minContrast) return dark;
  return null;
}

/// The screens were built as dark chrome with light dialogs. A light
/// background, or accent text that disappears on the dialog paper, is rejected.
String? _chrome(ThemeColors colors) {
  if (relativeLuminance(colors.background) > 0.2) {
    return 'background must stay dark';
  }
  if (relativeLuminance(colors.onBackground) < 0.7) {
    return 'text on the background must stay light';
  }
  if (relativeLuminance(colors.surface) > 0.3) {
    return 'surface must stay dark';
  }
  if (contrastRatio(dialogPaper, colors.onAccent) < minContrast) {
    return 'onAccent is hard to read on dialogs';
  }
  return null;
}
