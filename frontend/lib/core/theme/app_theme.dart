import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// Carries configuration flag indicating whether runtime Google Font fetching is enabled.
@immutable
class TypographyMode extends ThemeExtension<TypographyMode> {
  const TypographyMode({required this.useGoogleFonts});

  final bool useGoogleFonts;

  @override
  TypographyMode copyWith({bool? useGoogleFonts}) =>
      TypographyMode(useGoogleFonts: useGoogleFonts ?? this.useGoogleFonts);

  @override
  TypographyMode lerp(ThemeExtension<TypographyMode>? other, double t) => this;
}

/// Provides Light and Dark Material [ThemeData] aligned with Stitch Design Systems.
class AppTheme {
  AppTheme._();

  static ThemeData light({bool useGoogleFonts = false}) =>
      _build(isDark: false, palette: LedgerPalette.light, useGoogleFonts: useGoogleFonts);

  static ThemeData dark({bool useGoogleFonts = false}) =>
      _build(isDark: true, palette: LedgerPalette.dark, useGoogleFonts: useGoogleFonts);

  /// System status & Android navigation bar style matching Light (white) and Dark (black).
  static SystemUiOverlayStyle systemOverlayStyle({required bool isDark}) {
    if (isDark) {
      return const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Color(0xFF000000),
        systemNavigationBarDividerColor: Color(0xFF000000),
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      );
    }
    return const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFFFFFFFF),
      systemNavigationBarDividerColor: Color(0xFFFFFFFF),
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static ThemeData _build({
    required bool isDark,
    required LedgerPalette palette,
    required bool useGoogleFonts,
  }) {
    final brightness = isDark ? Brightness.dark : Brightness.light;
    final overlayStyle = systemOverlayStyle(isDark: isDark);
    final baseScheme = ColorScheme(
      brightness: brightness,
      primary: palette.primaryAction,
      onPrimary: palette.onPrimaryAction,
      secondary: palette.inflow,
      onSecondary: palette.inflowOnContainer,
      error: palette.outflow,
      onError: palette.outflowOnContainer,
      surface: palette.surfaceLow,
      onSurface: palette.textPrimary,
      outline: palette.outline,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: AppTypography.uiFontFamily,
      fontFamilyFallback: AppTypography.uiFontFallback,
      colorScheme: baseScheme,
      scaffoldBackgroundColor: palette.background,
      dividerColor: palette.outline,
      textTheme: AppTypography.buildTextTheme(
        isDark: isDark,
        primaryText: palette.textPrimary,
        mutedText: palette.textMuted,
        useGoogleFonts: useGoogleFonts,
      ).apply(
        fontFamily: AppTypography.uiFontFamily,
        fontFamilyFallback: AppTypography.uiFontFallback,
      ),
      cardTheme: CardThemeData(
        color: palette.surfaceLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.outline),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: palette.background,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: overlayStyle,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: palette.primaryAction,
          foregroundColor: palette.onPrimaryAction,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.uiFontFamily,
            fontFamilyFallback: AppTypography.uiFontFallback,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          side: BorderSide(color: palette.outline),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.uiFontFamily,
            fontFamilyFallback: AppTypography.uiFontFallback,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.primaryAction,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontFamily: AppTypography.uiFontFamily,
            fontFamilyFallback: AppTypography.uiFontFallback,
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceLow,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: palette.primaryAction, width: 1.8),
        ),
      ),
      extensions: [
        palette,
        TypographyMode(useGoogleFonts: useGoogleFonts),
      ],
    );
  }
}

/// Extension reading active [TypographyMode] cleanly inside widgets.
extension TypographyModeContext on BuildContext {
  bool get useGoogleFonts =>
      Theme.of(this).extension<TypographyMode>()?.useGoogleFonts ?? true;
}
