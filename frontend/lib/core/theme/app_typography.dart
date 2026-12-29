import 'package:flutter/material.dart';

/// Offline typography helpers matching Stitch Light & Dark proportions.
class AppTypography {
  AppTypography._();

  static TextTheme buildTextTheme({
    required bool isDark,
    required Color primaryText,
    required Color mutedText,
    bool useGoogleFonts = false,
  }) {
    return TextTheme(
      headlineLarge: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: -0.5,
      ),
      headlineMedium: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: -0.3,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: primaryText,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: primaryText,
      ),
      bodyLarge: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: primaryText,
      ),
      bodyMedium: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: mutedText,
      ),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: primaryText,
        letterSpacing: 0.6,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: mutedText,
        letterSpacing: 0.8,
      ),
    );
  }

  /// Primary UI font family matching KasirKu Simple for friendly legibility.
  static const String uiFontFamily = 'Segoe UI';

  /// Cross-platform humanist sans-serif fallback stack.
  static const List<String> uiFontFallback = <String>[
    'Segoe UI',
    'SF Pro Display',
    'SF Pro Text',
    'Inter',
    'Roboto',
    'Helvetica Neue',
    'Arial',
    'sans-serif',
  ];

  /// Clean sans-serif text style with tabular figures for currency amounts and labels.
  static TextStyle monoStyle({
    required Color color,
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w600,
    double? letterSpacing,
    bool useGoogleFonts = false,
  }) {
    return TextStyle(
      fontFamily: uiFontFamily,
      fontFamilyFallback: uiFontFallback,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing ?? 0.1,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// True monospace style reserved only for technical hashes or audit signatures.
  static TextStyle technicalMonoStyle({
    required Color color,
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w500,
  }) {
    return TextStyle(
      fontFamily: 'monospace',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
