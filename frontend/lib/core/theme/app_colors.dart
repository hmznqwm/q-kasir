import 'package:flutter/material.dart';

/// Theme extension carrying exact Stitch Light & Dark tokens for Quick Cashflow Ledger.
@immutable
class LedgerPalette extends ThemeExtension<LedgerPalette> {
  const LedgerPalette({
    required this.background,
    required this.surfaceLow,
    required this.surface,
    required this.surfaceHigh,
    required this.surfaceHighest,
    required this.primaryAction,
    required this.onPrimaryAction,
    required this.textPrimary,
    required this.textMuted,
    required this.outline,
    required this.outlineStrong,
    required this.inflow,
    required this.inflowBg,
    required this.inflowOnContainer,
    required this.outflow,
    required this.outflowBg,
    required this.outflowOnContainer,
    required this.velocityBg,
    required this.velocityText,
    required this.chartLine,
    required this.chartFill,
    required this.chartGrid,
    required this.navBg,
    required this.navActiveBg,
  });

  final Color background;
  final Color surfaceLow;
  final Color surface;
  final Color surfaceHigh;
  final Color surfaceHighest;
  final Color primaryAction;
  final Color onPrimaryAction;
  final Color textPrimary;
  final Color textMuted;
  final Color outline;
  final Color outlineStrong;
  final Color inflow;
  final Color inflowBg;
  final Color inflowOnContainer;
  final Color outflow;
  final Color outflowBg;
  final Color outflowOnContainer;
  final Color velocityBg;
  final Color velocityText;
  final Color chartLine;
  final Color chartFill;
  final Color chartGrid;
  final Color navBg;
  final Color navActiveBg;

  /// KasirKu Simple inspired Warm Slate & Cobalt Ledger (Light Theme).
  static const LedgerPalette light = LedgerPalette(
    background: Color(0xFFF8FAFC),
    surfaceLow: Color(0xFFFFFFFF),
    surface: Color(0xFFF1F5F9),
    surfaceHigh: Color(0xFFE2E8F0),
    surfaceHighest: Color(0xFFCBD5E1),
    primaryAction: Color(0xFF2563EB),
    onPrimaryAction: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF0F172A),
    textMuted: Color(0xFF64748B),
    outline: Color(0xFFE2E8F0),
    outlineStrong: Color(0xFFCBD5E1),
    inflow: Color(0xFF16A34A),
    inflowBg: Color(0xFFF0FDF4),
    inflowOnContainer: Color(0xFF15803D),
    outflow: Color(0xFFDC2626),
    outflowBg: Color(0xFFFEF2F2),
    outflowOnContainer: Color(0xFFDC2626),
    velocityBg: Color(0xFF1E40AF),
    velocityText: Color(0xFFFFFFFF),
    chartLine: Color(0xFF2563EB),
    chartFill: Color(0x222563EB),
    chartGrid: Color(0xFFE2E8F0),
    navBg: Color(0xFFFFFFFF),
    navActiveBg: Color(0xFFDBEAFE),
  );

  /// Friendly Night-Shift Slate Ledger (Dark Theme).
  static const LedgerPalette dark = LedgerPalette(
    background: Color(0xFF0F172A),
    surfaceLow: Color(0xFF1E293B),
    surface: Color(0xFF162032),
    surfaceHigh: Color(0xFF273549),
    surfaceHighest: Color(0xFF334155),
    primaryAction: Color(0xFF3B82F6),
    onPrimaryAction: Color(0xFFFFFFFF),
    textPrimary: Color(0xFFF8FAFC),
    textMuted: Color(0xFF94A3B8),
    outline: Color(0xFF334155),
    outlineStrong: Color(0xFF475569),
    inflow: Color(0xFF22C55E),
    inflowBg: Color(0xFF064E3B),
    inflowOnContainer: Color(0xFF6EE7B7),
    outflow: Color(0xFFF87171),
    outflowBg: Color(0xFF450A0A),
    outflowOnContainer: Color(0xFFFCA5A5),
    velocityBg: Color(0xFF1E3A8A),
    velocityText: Color(0xFFF8FAFC),
    chartLine: Color(0xFF60A5FA),
    chartFill: Color(0x263B82F6),
    chartGrid: Color(0xFF334155),
    navBg: Color(0xFF000000),
    navActiveBg: Color(0xFF1E293B),
  );

  @override
  LedgerPalette copyWith({
    Color? background,
    Color? surfaceLow,
    Color? surface,
    Color? surfaceHigh,
    Color? surfaceHighest,
    Color? primaryAction,
    Color? onPrimaryAction,
    Color? textPrimary,
    Color? textMuted,
    Color? outline,
    Color? outlineStrong,
    Color? inflow,
    Color? inflowBg,
    Color? inflowOnContainer,
    Color? outflow,
    Color? outflowBg,
    Color? outflowOnContainer,
    Color? velocityBg,
    Color? velocityText,
    Color? chartLine,
    Color? chartFill,
    Color? chartGrid,
    Color? navBg,
    Color? navActiveBg,
  }) {
    return LedgerPalette(
      background: background ?? this.background,
      surfaceLow: surfaceLow ?? this.surfaceLow,
      surface: surface ?? this.surface,
      surfaceHigh: surfaceHigh ?? this.surfaceHigh,
      surfaceHighest: surfaceHighest ?? this.surfaceHighest,
      primaryAction: primaryAction ?? this.primaryAction,
      onPrimaryAction: onPrimaryAction ?? this.onPrimaryAction,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      inflow: inflow ?? this.inflow,
      inflowBg: inflowBg ?? this.inflowBg,
      inflowOnContainer: inflowOnContainer ?? this.inflowOnContainer,
      outflow: outflow ?? this.outflow,
      outflowBg: outflowBg ?? this.outflowBg,
      outflowOnContainer: outflowOnContainer ?? this.outflowOnContainer,
      velocityBg: velocityBg ?? this.velocityBg,
      velocityText: velocityText ?? this.velocityText,
      chartLine: chartLine ?? this.chartLine,
      chartFill: chartFill ?? this.chartFill,
      chartGrid: chartGrid ?? this.chartGrid,
      navBg: navBg ?? this.navBg,
      navActiveBg: navActiveBg ?? this.navActiveBg,
    );
  }

  @override
  LedgerPalette lerp(ThemeExtension<LedgerPalette>? other, double t) {
    if (other is! LedgerPalette) return this;
    return LedgerPalette(
      background: Color.lerp(background, other.background, t)!,
      surfaceLow: Color.lerp(surfaceLow, other.surfaceLow, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceHigh: Color.lerp(surfaceHigh, other.surfaceHigh, t)!,
      surfaceHighest: Color.lerp(surfaceHighest, other.surfaceHighest, t)!,
      primaryAction: Color.lerp(primaryAction, other.primaryAction, t)!,
      onPrimaryAction: Color.lerp(onPrimaryAction, other.onPrimaryAction, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineStrong: Color.lerp(outlineStrong, other.outlineStrong, t)!,
      inflow: Color.lerp(inflow, other.inflow, t)!,
      inflowBg: Color.lerp(inflowBg, other.inflowBg, t)!,
      inflowOnContainer:
          Color.lerp(inflowOnContainer, other.inflowOnContainer, t)!,
      outflow: Color.lerp(outflow, other.outflow, t)!,
      outflowBg: Color.lerp(outflowBg, other.outflowBg, t)!,
      outflowOnContainer:
          Color.lerp(outflowOnContainer, other.outflowOnContainer, t)!,
      velocityBg: Color.lerp(velocityBg, other.velocityBg, t)!,
      velocityText: Color.lerp(velocityText, other.velocityText, t)!,
      chartLine: Color.lerp(chartLine, other.chartLine, t)!,
      chartFill: Color.lerp(chartFill, other.chartFill, t)!,
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navActiveBg: Color.lerp(navActiveBg, other.navActiveBg, t)!,
    );
  }
}

/// Convenience accessor for the active [LedgerPalette].
extension LedgerThemeContext on BuildContext {
  LedgerPalette get palette =>
      Theme.of(this).extension<LedgerPalette>() ?? LedgerPalette.light;
}
