import 'package:flutter/material.dart';
import 'package:rc_contract/rc_contract.dart';

import 'theme/snippet_colors.dart';
import 'theme/snippet_fonts.dart';

class AppTheme {
  static const String appName = 'Snippet';
  static const String tagline = 'Bible verse quote cards';
  static const String version = '1.0.0';
  static const String privacyPolicyUrl = 'https://snippetverses.app/privacy';

  /// The Cobalt swipe design is a single dark-chrome theme.
  static ThemeData cobaltSwipe() => _build(SnippetColors.cobaltSwipe);

  /// [colors] null, or the built-in tokens, keep [cobaltSwipe].
  static ThemeData forColors(ThemeColors? colors) {
    if (colors == null || colors.matchesBuiltin) return cobaltSwipe();
    return _build(
      SnippetColors.fromRemote(
        primary: Color(0xFF000000 | colors.primary),
        accent: Color(0xFF000000 | colors.accent),
        background: Color(0xFF000000 | colors.background),
        surface: Color(0xFF000000 | colors.surface),
        onPrimary: Color(0xFF000000 | colors.onPrimary),
        onAccent: Color(0xFF000000 | colors.onAccent),
        onBackground: Color(0xFF000000 | colors.onBackground),
        onSurface: Color(0xFF000000 | colors.onSurface),
        secondary: colors.secondary == null
            ? null
            : Color(0xFF000000 | colors.secondary!),
        onSecondary: colors.onSecondary == null
            ? null
            : Color(0xFF000000 | colors.onSecondary!),
      ),
    );
  }

  static ThemeData _build(SnippetColors c) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.cobalt,
          brightness: Brightness.dark,
        ).copyWith(
          primary: c.cobalt,
          onPrimary: c.white,
          secondary: c.lime,
          onSecondary: c.ink,
          surface: c.black,
          onSurface: c.white,
          error: c.danger,
        );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.black,
      fontFamily: SnippetFonts.sans,
      extensions: [c],
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.lime,
        contentTextStyle: SnippetFonts.body(15, color: c.ink),
        shape: const StadiumBorder(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.stone,
        titleTextStyle: SnippetFonts.display(24, color: c.ink),
        contentTextStyle: SnippetFonts.body(16, color: c.inkDim),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: c.cobalt),
      ),
    );
  }
}
