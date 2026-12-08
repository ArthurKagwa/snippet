import 'dart:convert';

import 'iso_date.dart';

enum OrnamentKind {
  star,
  holly,
  snowflake;

  static OrnamentKind? parse(Object? value) {
    if (value is! String) return null;
    for (final kind in values) {
      if (kind.name == value) return kind;
    }
    return null;
  }
}

class FestiveSpec {
  const FestiveSpec({
    required this.enabled,
    required this.styles,
    this.start,
    this.end,
  });

  static const off = FestiveSpec(enabled: false, styles: {});

  final bool enabled;
  final DateTime? start;
  final DateTime? end;
  final Map<String, OrnamentKind> styles;

  /// True when the season flag is on and [day] is inside the optional window.
  bool activeOn(DateTime day) {
    if (!enabled) return false;
    final from = start;
    final until = end;
    if (from == null && until == null) return true;
    if (from == null || until == null) return false;
    return dateInRange(day, from, until);
  }

  OrnamentKind? kindFor(String styleId, DateTime day) {
    if (!activeOn(day)) return null;
    return styles[styleId];
  }

  @override
  bool operator ==(Object other) =>
      other is FestiveSpec &&
      other.enabled == enabled &&
      other.start == start &&
      other.end == end &&
      _same(other.styles, styles);

  @override
  int get hashCode => Object.hash(enabled, start, end, styles.length);
}

bool _same(Map<String, OrnamentKind> a, Map<String, OrnamentKind> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}

sealed class FestiveParse {
  const FestiveParse();
}

class FestiveAbsent extends FestiveParse {
  const FestiveAbsent();
}

class FestiveInvalid extends FestiveParse {
  const FestiveInvalid(this.reason);

  final String reason;
}

class FestiveReady extends FestiveParse {
  const FestiveReady(this.spec, {required this.raw});

  final FestiveSpec spec;
  final String raw;
}

/// Empty or `{}` draws nothing. [end] is exclusive. [styles] maps a style id
/// to `star`, `holly`, or `snowflake`.
FestiveParse parseFestive(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed == '{}') return const FestiveAbsent();
  final Object? decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException {
    return const FestiveInvalid('festive config is not JSON');
  }
  if (decoded is! Map) {
    return const FestiveInvalid('festive config must be an object');
  }
  if (decoded['enabled'] is! bool) {
    return const FestiveInvalid('festive enabled must be true or false');
  }
  final startRaw = decoded['start'];
  final endRaw = decoded['end'];
  DateTime? start;
  DateTime? end;
  if (startRaw != null || endRaw != null) {
    start = startRaw is String ? parseIsoDate(startRaw) : null;
    end = endRaw is String ? parseIsoDate(endRaw) : null;
    if (start == null || end == null || !start.isBefore(end)) {
      return const FestiveInvalid('festive start and end must be a real range');
    }
  }
  final stylesRaw = decoded['styles'];
  if (stylesRaw is! Map) {
    return const FestiveInvalid('festive styles must be an object');
  }
  final styles = <String, OrnamentKind>{};
  for (final entry in stylesRaw.entries) {
    if (entry.key is! String || (entry.key as String).trim().isEmpty) {
      return const FestiveInvalid('festive style ids must be strings');
    }
    final kind = OrnamentKind.parse(entry.value);
    if (kind == null) {
      return FestiveInvalid('unknown ornament for ${entry.key}');
    }
    styles[entry.key as String] = kind;
  }
  return FestiveReady(
    FestiveSpec(
      enabled: decoded['enabled'] as bool,
      start: start,
      end: end,
      styles: styles,
    ),
    raw: trimmed,
  );
}
