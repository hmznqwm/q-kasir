import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';

/// Shared 3-tab bottom navigation bar (`DASHBOARD`, `PENCATATAN`, `RIWAYAT`).
/// Preserves Pure White (`#FFFFFF`) in Light mode and Pure Black (`#000000`) in Dark mode.
class LedgerBottomNav extends StatelessWidget {
  const LedgerBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeAccent = isDark ? const Color(0xFF60A5FA) : p.primaryAction;

    const items = [
      (icon: Icons.dashboard_rounded, label: 'DASHBOARD'),
      (icon: Icons.point_of_sale_rounded, label: 'PENCATATAN'),
      (icon: Icons.receipt_long_rounded, label: 'RIWAYAT'),
    ];

    return Container(
      decoration: BoxDecoration(
        color: p.navBg,
        border: Border(top: BorderSide(color: p.outline)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final selected = index == currentIndex;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Material(
                    color: selected ? p.navActiveBg : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      key: ValueKey('nav_tab_$index'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onTap(index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.icon,
                              size: 22,
                              color: selected ? activeAccent : p.textMuted,
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                item.label,
                                maxLines: 1,
                                style: AppTypography.monoStyle(
                                  color: selected ? activeAccent : p.textMuted,
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  letterSpacing: 0.1,
                                  useGoogleFonts: useFonts,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
