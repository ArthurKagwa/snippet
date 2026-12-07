import 'dart:math' as math;

/// Smallest contrast ratio accepted for a text colour on its fill.
const minContrast = 4.5;

/// `#RRGGBB` or `#AARRGGBB` as `0xRRGGBB`. Alpha is ignored.
int? parseRgb(Object? value) {
  if (value is! String) return null;
  final hex = value.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex) &&
      !RegExp(r'^[0-9a-fA-F]{8}$').hasMatch(hex)) {
    return null;
  }
  final rgb = hex.length == 8 ? hex.substring(2) : hex;
  return int.parse(rgb, radix: 16);
}

String rgbHex(int rgb) =>
    '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

double _channel(int value) {
  final s = value / 255;
  if (s <= 0.04045) return s / 12.92;
  return math.pow((s + 0.055) / 1.055, 2.4).toDouble();
}

/// WCAG relative luminance of an opaque [rgb] colour (`0xRRGGBB`).
double relativeLuminance(int rgb) {
  final r = (rgb >> 16) & 0xFF;
  final g = (rgb >> 8) & 0xFF;
  final b = rgb & 0xFF;
  return 0.2126 * _channel(r) + 0.7152 * _channel(g) + 0.0722 * _channel(b);
}

/// WCAG contrast ratio. 1 is identical; 21 is black on white.
double contrastRatio(int a, int b) {
  final l1 = relativeLuminance(a);
  final l2 = relativeLuminance(b);
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);
  return (hi + 0.05) / (lo + 0.05);
}
