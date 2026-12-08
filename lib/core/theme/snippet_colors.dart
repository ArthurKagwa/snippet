import 'package:flutter/material.dart';

/// App chrome color tokens (Cobalt swipe design). Card art has its own
/// palettes in `cards/card_palettes.dart`.
@immutable
class SnippetColors extends ThemeExtension<SnippetColors> {
  const SnippetColors({
    required this.cobalt,
    required this.cobaltDeep,
    required this.black,
    required this.white,
    required this.line,
    required this.lineDark,
    required this.mist,
    required this.mistFaint,
    required this.lime,
    required this.stone,
    required this.stone2,
    required this.ink,
    required this.inkDim,
    required this.surfaceDark,
    required this.archLine,
    required this.track,
    required this.scrim,
    required this.shadow,
    required this.danger,
    required this.googleBlue,
    required this.googleGreen,
    required this.googleYellow,
    required this.googleRed,
    required this.header,
    required this.onHeader,
  });

  static const SnippetColors cobaltSwipe = SnippetColors(
    cobalt: Color(0xFF2433D6),
    cobaltDeep: Color(0xFF121A7E),
    black: Color(0xFF0B0B0D),
    white: Color(0xFFF7F7FF),
    line: Color(0x47F7F7FF),
    lineDark: Color(0xFF26262B),
    mist: Color(0xFFC3C9FF),
    mistFaint: Color(0xFF8A90B8),
    lime: Color(0xFFD9F75B),
    stone: Color(0xFFF1EEE8),
    stone2: Color(0xFFE4E0D8),
    ink: Color(0xFF10133F),
    inkDim: Color(0xFF4A4E7A),
    surfaceDark: Color(0xFF1A1A1F),
    archLine: Color(0xFF3A3D5C),
    track: Color(0x4DF7F7FF),
    scrim: Color(0x8C000000),
    shadow: Color(0x80000000),
    danger: Color(0xFFFF8A80),
    googleBlue: Color(0xFF4285F4),
    googleGreen: Color(0xFF34A853),
    googleYellow: Color(0xFFFBBC05),
    googleRed: Color(0xFFEA4335),
    header: Color(0xFF2433D6),
    onHeader: Color(0xFFF7F7FF),
  );

  final Color cobalt;
  final Color cobaltDeep;
  final Color black;
  final Color white;
  final Color line;
  final Color lineDark;
  final Color mist;
  final Color mistFaint;
  final Color lime;
  final Color stone;
  final Color stone2;
  final Color ink;
  final Color inkDim;
  final Color surfaceDark;
  final Color archLine;
  final Color track;
  final Color scrim;
  final Color shadow;
  final Color danger;
  final Color googleBlue;
  final Color googleGreen;
  final Color googleYellow;
  final Color googleRed;

  /// Top band and, when it differs from [cobalt], the selected nav pill.
  final Color header;
  final Color onHeader;

  /// Chrome from a validated Remote Config theme. Dialog paper and the
  /// Google brand colours stay as shipped.
  factory SnippetColors.fromRemote({
    required Color primary,
    required Color accent,
    required Color background,
    required Color surface,
    required Color onPrimary,
    required Color onAccent,
    required Color onBackground,
    required Color onSurface,
    Color? secondary,
    Color? onSecondary,
  }) {
    final builtin = cobaltSwipe;
    Color mix(Color a, Color b, double t) => Color.lerp(a, b, t)!;
    final headerFill = secondary ?? primary;
    return SnippetColors(
      cobalt: primary,
      cobaltDeep: mix(headerFill, const Color(0xFF000000), 0.45),
      black: background,
      white: onBackground,
      line: onPrimary.withValues(alpha: 0.28),
      lineDark: mix(background, onBackground, 0.16),
      mist: mix(onSurface, background, 0.28),
      mistFaint: mix(onSurface, background, 0.5),
      lime: accent,
      stone: builtin.stone,
      stone2: builtin.stone2,
      ink: onAccent,
      inkDim: mix(onAccent, const Color(0xFFFFFFFF), 0.42),
      surfaceDark: surface,
      archLine: mix(background, onBackground, 0.22),
      track: onSurface.withValues(alpha: 0.3),
      scrim: builtin.scrim,
      shadow: builtin.shadow,
      danger: builtin.danger,
      googleBlue: builtin.googleBlue,
      googleGreen: builtin.googleGreen,
      googleYellow: builtin.googleYellow,
      googleRed: builtin.googleRed,
      header: headerFill,
      onHeader: onSecondary ?? onPrimary,
    );
  }

  @override
  SnippetColors copyWith() => this;

  @override
  SnippetColors lerp(SnippetColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return SnippetColors(
      cobalt: mix(cobalt, other.cobalt),
      cobaltDeep: mix(cobaltDeep, other.cobaltDeep),
      black: mix(black, other.black),
      white: mix(white, other.white),
      line: mix(line, other.line),
      lineDark: mix(lineDark, other.lineDark),
      mist: mix(mist, other.mist),
      mistFaint: mix(mistFaint, other.mistFaint),
      lime: mix(lime, other.lime),
      stone: mix(stone, other.stone),
      stone2: mix(stone2, other.stone2),
      ink: mix(ink, other.ink),
      inkDim: mix(inkDim, other.inkDim),
      surfaceDark: mix(surfaceDark, other.surfaceDark),
      archLine: mix(archLine, other.archLine),
      track: mix(track, other.track),
      scrim: mix(scrim, other.scrim),
      shadow: mix(shadow, other.shadow),
      danger: mix(danger, other.danger),
      googleBlue: mix(googleBlue, other.googleBlue),
      googleGreen: mix(googleGreen, other.googleGreen),
      googleYellow: mix(googleYellow, other.googleYellow),
      googleRed: mix(googleRed, other.googleRed),
      header: mix(header, other.header),
      onHeader: mix(onHeader, other.onHeader),
    );
  }
}

extension SnippetColorsX on BuildContext {
  SnippetColors get colors =>
      Theme.of(this).extension<SnippetColors>() ?? SnippetColors.cobaltSwipe;
}
