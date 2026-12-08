import 'dart:convert';
import 'dart:typed_data';

import 'iso_date.dart';

/// Hosts a wordmark URL may use. Anything else is rejected.
bool logoHostAllowed(String host) {
  final name = host.toLowerCase();
  if (name == 'firebasestorage.googleapis.com') return true;
  if (name == 'storage.googleapis.com') return true;
  const suffix = '.firebasestorage.app';
  return name.endsWith(suffix) && name.length > suffix.length;
}

/// Bundled wordmark with a little frost. Older apps ignore this and keep
/// the plain mark, because they only understand a hosted url.
const frostMark = 'frost';

class LogoSpec {
  const LogoSpec({this.url, this.mark, this.start, this.end});

  /// Hosted image. Null when [mark] names a bundled drawing.
  final Uri? url;

  /// A bundled drawing, or null when [url] is the wordmark.
  final String? mark;
  final DateTime? start;
  final DateTime? end;

  bool activeOn(DateTime day) {
    final from = start;
    final until = end;
    if (from == null && until == null) return true;
    if (from == null || until == null) return false;
    return dateInRange(day, from, until);
  }

  @override
  bool operator ==(Object other) =>
      other is LogoSpec &&
      other.url == url &&
      other.mark == mark &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(url, mark, start, end);
}

sealed class LogoParse {
  const LogoParse();
}

class LogoAbsent extends LogoParse {
  const LogoAbsent();
}

class LogoInvalid extends LogoParse {
  const LogoInvalid(this.reason);

  final String reason;
}

class LogoReady extends LogoParse {
  const LogoReady(this.spec, {required this.raw});

  final LogoSpec spec;
  final String raw;
}

/// Empty or `{}` keeps the drawn wordmark. A url must be https on an
/// allowlisted host. [start] and [end] are optional and must arrive together;
/// [end] is exclusive.
LogoParse parseLogo(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed == '{}') return const LogoAbsent();
  final Object? decoded;
  try {
    decoded = jsonDecode(trimmed);
  } on FormatException {
    return const LogoInvalid('logo is not JSON');
  }
  if (decoded is! Map) return const LogoInvalid('logo must be an object');
  final markValue = decoded['mark'];
  if (markValue != null && markValue != frostMark) {
    return const LogoInvalid('logo mark is not known');
  }
  final mark = markValue == frostMark ? frostMark : null;
  final dates = _window(decoded);
  if (dates is String) return LogoInvalid(dates);
  final (start, end) = dates as (DateTime?, DateTime?);
  final urlValue = decoded['url'];
  if (urlValue == null || (urlValue is String && urlValue.trim().isEmpty)) {
    if (mark == frostMark) {
      return LogoReady(
        LogoSpec(mark: mark, start: start, end: end),
        raw: trimmed,
      );
    }
    final onlyDates = decoded.keys.every(
      (key) => key == 'start' || key == 'end',
    );
    if (onlyDates) return const LogoAbsent();
    return const LogoInvalid('logo url is missing');
  }
  if (urlValue is! String) {
    return const LogoInvalid('logo url must be a string');
  }
  final uri = Uri.tryParse(urlValue.trim());
  if (uri == null || !uri.hasScheme) {
    return const LogoInvalid('logo url is not a URL');
  }
  if (uri.scheme != 'https') return const LogoInvalid('logo url must be https');
  if (uri.userInfo.isNotEmpty) {
    return const LogoInvalid('logo url must not carry credentials');
  }
  if (!logoHostAllowed(uri.host)) {
    return const LogoInvalid('logo host is not allowlisted');
  }
  if (uri.path.isEmpty || uri.path == '/') {
    return const LogoInvalid('logo url has no path');
  }
  return LogoReady(
    LogoSpec(url: uri, mark: mark, start: start, end: end),
    raw: trimmed,
  );
}

/// A date pair, or an error string. Both dates may be absent.
Object _window(Map decoded) {
  final startRaw = decoded['start'];
  final endRaw = decoded['end'];
  if (startRaw == null && endRaw == null) return (null, null);
  final start = startRaw is String ? parseIsoDate(startRaw) : null;
  final end = endRaw is String ? parseIsoDate(endRaw) : null;
  if (start == null || end == null || !start.isBefore(end)) {
    return 'logo start and end must be a real range';
  }
  return (start, end);
}

/// PNG, JPEG, or WebP, at most 512 KB. The content type must match the bytes.
String? validateLogoBytes({
  required String contentType,
  required List<int> bytes,
}) {
  if (bytes.isEmpty) return 'logo image is empty';
  if (bytes.length > logoMaxBytes) return 'logo image is larger than 512 KB';
  final mime = contentType.split(';').first.trim().toLowerCase();
  final sniffed = sniffImage(bytes);
  if (sniffed == null) return 'logo image must be png, jpeg, or webp';
  if (mime != sniffed) return 'logo content type does not match the file';
  return null;
}

const logoMaxBytes = 512 * 1024;

/// Longest edge the app will decode. Larger images are rejected.
const logoMaxEdge = 2048;

String? sniffImage(List<int> bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return null;
}

Uint8List asBytes(List<int> bytes) =>
    bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
