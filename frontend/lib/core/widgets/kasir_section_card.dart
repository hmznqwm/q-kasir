import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';

/// KasirKu Simple-inspired card container with soft border, elevation shadow,
/// and optional gradient highlight for primary KPI / warung summary blocks.
class KasirSectionCard extends StatelessWidget {
  /// Creates a [KasirSectionCard].
  const KasirSectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 16,
    this.backgroundColor,
    this.borderColor,
    this.gradient,
    this.glowColor,
    this.onTap,
  });

  /// Inner card body.
  final Widget child;

  /// Inner padding around [child].
  final EdgeInsetsGeometry padding;

  /// Corner radius (`16` by default for modern rounded warmth).
  final double borderRadius;

  /// Override surface fill color when [gradient] is omitted.
  final Color? backgroundColor;

  /// Override border color. When [gradient] is set and [borderColor] is null,
  /// no harsh stroke is drawn.
  final Color? borderColor;

  /// Optional rich gradient background (used on primary Hero / KPI cards).
  final Gradient? gradient;

  /// Optional shadow tint color when [gradient] is provided.
  final Color? glowColor;

  /// Optional tap handler wrapping content cleanly inside rounded InkWell.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);

    final shadows = gradient != null
        ? [
            BoxShadow(
              color: (glowColor ?? p.primaryAction).withValues(
                alpha: isDark ? 0.28 : 0.22,
              ),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ]
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ];

    final effectiveBorder = borderColor != null
        ? Border.all(color: borderColor!)
        : (gradient == null ? Border.all(color: p.outline) : null);

    final content = Padding(padding: padding, child: child);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: gradient == null ? (backgroundColor ?? p.surfaceLow) : null,
        gradient: gradient,
        borderRadius: radius,
        border: effectiveBorder,
        boxShadow: shadows,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: onTap != null
            ? InkWell(
                borderRadius: radius,
                onTap: onTap,
                child: content,
              )
            : content,
      ),
    );
  }
}

/// Tinted rounded icon container adapted from KasirKu Simple `StatCard`.
class KasirTintedIcon extends StatelessWidget {
  /// Creates a [KasirTintedIcon].
  const KasirTintedIcon({
    super.key,
    required this.icon,
    required this.color,
    this.iconColor,
    this.size = 20,
    this.padding = 8,
    this.borderRadius = 10,
    this.backgroundAlpha = 0.12,
  });

  /// Icon glyph to render inside the tinted badge.
  final IconData icon;

  /// Accent color used for tint background (and icon unless [iconColor] is given).
  final Color color;

  /// Optional explicit icon foreground override (e.g. white on a glass badge).
  final Color? iconColor;

  /// Icon size in logical pixels.
  final double size;

  /// Padding around the icon.
  final double padding;

  /// Container corner radius.
  final double borderRadius;

  /// Opacity applied to [color] for the badge container fill.
  final double backgroundAlpha;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: color.withValues(alpha: backgroundAlpha),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Icon(icon, size: size, color: iconColor ?? color),
    );
  }
}

