import 'dart:convert';

import 'card_styles_doc.dart';
import 'festive_spec.dart';
import 'logo_spec.dart';
import 'theme_spec.dart';
import 'verse_ref.dart';
import 'iso_date.dart';

/// Parameters the admin service may replace. Update policy stays untouched.
const mutableParameterKeys = {
  'verse_calendar',
  'fallback_verse',
  'featured_verses',
  'announcement',
  'card_styles',
  'invite_message',
  'share_caption',
  'app_theme',
  'app_logo',
  'festive',
};

const frozenParameterKeys = {
  'min_android_build',
  'android_update_title',
  'android_update_message',
};

const parameterValueTypes = {
  'verse_calendar': 'JSON',
  'fallback_verse': 'STRING',
  'featured_verses': 'JSON',
  'announcement': 'STRING',
  'card_styles': 'JSON',
  'invite_message': 'STRING',
  'share_caption': 'STRING',
  'app_theme': 'JSON',
  'app_logo': 'JSON',
  'festive': 'JSON',
};

const parameterDescriptions = {
  'app_theme': 'JSON colours: primary, accent, background, surface, optional secondary and on* text (#RRGGBB). seasonal adds start and end (end exclusive). Empty, malformed, or weak contrast uses the built-in theme.',
  'app_logo': 'JSON home wordmark: url, optional start and end (end exclusive). HTTPS only on firebasestorage.googleapis.com, storage.googleapis.com, or *.firebasestorage.app. Empty or invalid uses the bundled mark.',
  'festive': 'JSON ornaments: enabled, optional start and end (end exclusive), and styles mapping a style id to star, holly, or snowflake. Empty or off draws none. Tight verses drop the ornament.',
};

const _placeholders = {
  '{reference}',
  '{translation}',
  '{verse}',
  '{reference_line}',
};

/// Null when [value] may be stored for [key]. JSON parameters accept either
/// a decoded value or a JSON string.
String? validateParameter(String key, Object? value) {
  if (!mutableParameterKeys.contains(key)) {
    return frozenParameterKeys.contains(key)
        ? '$key is not updated by this service'
        : 'unknown parameter $key';
  }
  return switch (key) {
    'verse_calendar' => _calendar(value),
    'fallback_verse' => _ref(value, emptyOk: true, label: 'fallback_verse'),
    'featured_verses' => _featured(value),
    'announcement' => _text(value, 180, 'announcement'),
    'invite_message' => _text(value, 400, 'invite_message'),
    'share_caption' => _caption(value),
    'card_styles' => _cardStyles(value),
    'app_theme' => _theme(value),
    'app_logo' => _logo(value),
    'festive' => _festive(value),
    _ => 'unknown parameter $key',
  };
}

String? _calendar(Object? value) {
  final decoded = _jsonValue(value);
  if (decoded is! Map) return 'verse_calendar must be a JSON object';
  for (final entry in decoded.entries) {
    if (entry.key is! String || parseIsoDate(entry.key as String) == null) {
      return 'verse_calendar has a bad date ${entry.key}';
    }
    if (entry.value is! String ||
        VerseRef.tryParse(entry.value as String) == null) {
      return 'verse_calendar has a bad reference ${entry.value}';
    }
  }
  return null;
}

String? _featured(Object? value) {
  final decoded = _jsonValue(value);
  if (decoded is! List) return 'featured_verses must be a JSON list';
  for (final item in decoded) {
    if (item is! String || VerseRef.tryParse(item) == null) {
      return 'featured_verses has a bad reference $item';
    }
  }
  return null;
}

String? _ref(Object? value, {required bool emptyOk, required String label}) {
  if (value is! String) return '$label must be a string';
  if (value.trim().isEmpty) return emptyOk ? null : '$label is empty';
  if (VerseRef.tryParse(value) == null) return '$label is not a reference';
  return null;
}

String? _text(Object? value, int max, String label) {
  if (value is! String) return '$label must be a string';
  if (value.trim().length > max) return '$label is longer than $max characters';
  return null;
}

String? _caption(Object? value) {
  final error = _text(value, 240, 'share_caption');
  if (error != null || value is! String) return error;
  final leftovers = value.replaceAllMapped(RegExp(r'\{[a-z_]+\}'), (match) {
    return _placeholders.contains(match.group(0)) ? '' : match.group(0)!;
  });
  if (leftovers.contains('{') || leftovers.contains('}')) {
    return 'share_caption has an unknown placeholder';
  }
  return null;
}

String? _cardStyles(Object? value) {
  final decoded = _jsonValue(value);
  if (decoded is! Map) return 'card_styles must be a JSON object';
  if (decoded.containsKey('default') || decoded.containsKey('conditions')) {
    final keys = decoded.keys.toSet();
    if (!keys.contains('default') && !keys.contains('conditions')) {
      return 'card_styles wrapper needs default or conditions';
    }
    if (keys.any((key) => key != 'default' && key != 'conditions')) {
      return 'card_styles wrapper has an unknown field';
    }
    if (decoded['default'] != null) {
      final error = validateCardStyles(_jsonValue(decoded['default']));
      if (error != null) return error;
    }
    final conditions = decoded['conditions'];
    if (conditions == null) return null;
    if (conditions is! Map) return 'card_styles conditions must be an object';
    for (final entry in conditions.entries) {
      if (entry.key is! String)
        return 'card_styles condition names must be strings';
      final error = validateCardStyles(_jsonValue(entry.value));
      if (error != null) return error;
    }
    return null;
  }
  return validateCardStyles(decoded);
}

String? _theme(Object? value) {
  final encoded = _asJsonText(value);
  if (encoded == null) return 'app_theme must be JSON';
  final parsed = parseTheme(encoded);
  return parsed is ThemeInvalid ? parsed.reason : null;
}

String? _logo(Object? value) {
  final encoded = _asJsonText(value);
  if (encoded == null) return 'app_logo must be JSON';
  final parsed = parseLogo(encoded);
  return parsed is LogoInvalid ? parsed.reason : null;
}

String? _festive(Object? value) {
  final encoded = _asJsonText(value);
  if (encoded == null) return 'festive must be JSON';
  final parsed = parseFestive(encoded);
  return parsed is FestiveInvalid ? parsed.reason : null;
}

Object? _jsonValue(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    try {
      return jsonDecode(trimmed);
    } on FormatException {
      return value;
    }
  }
  return value;
}

String? _asJsonText(Object? value) {
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return trimmed;
    try {
      jsonDecode(trimmed);
    } on FormatException {
      return null;
    }
    return trimmed;
  }
  if (value is Map || value is List) return jsonEncode(value);
  return null;
}

/// The string stored in a Remote Config parameter value.
String encodeParameter(String key, Object? value) {
  if (parameterValueTypes[key] == 'STRING') return value as String;
  if (value is String)
    return value.trim().isEmpty ? value.trim() : value.trim();
  return jsonEncode(value);
}
