import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// Stacks label and potentially long value vertically (`Stacked Below`) to prevent overflows.
class AdaptiveKvBlock extends StatelessWidget {
  const AdaptiveKvBlock({
    super.key,
    required this.label,
    required this.value,
    this.subtitle,
    this.valueColor,
    this.labelColor,
    this.valueFontSize = 16,
    this.trailingWidget,
  });

  final String label;
  final String value;
  final String? subtitle;
  final Color? valueColor;
  final Color? labelColor;
  final double valueFontSize;
  final Widget? trailingWidget;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.monoStyle(
            color: labelColor ?? p.textMuted,
            fontSize: 12,
            letterSpacing: 0.1,
            useGoogleFonts: useFonts,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: Text(
            value,
            style: AppTypography.monoStyle(
              color: valueColor ?? p.textPrimary,
              fontSize: valueFontSize,
              fontWeight: FontWeight.w700,
              useGoogleFonts: useFonts,
            ),
          ),
        ),
        if (trailingWidget != null) ...[
          const SizedBox(height: 8),
          trailingWidget!,
        ],
        if (subtitle != null && subtitle!.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: AppTypography.monoStyle(
              color: p.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              useGoogleFonts: useFonts,
            ),
          ),
        ],
      ],
    );
  }
}
