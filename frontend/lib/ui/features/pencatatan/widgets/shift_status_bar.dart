import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';

/// Displays active cashier shift and POS terminal identifier in a friendly rounded card.
class ShiftStatusBar extends StatelessWidget {
  /// Creates a [ShiftStatusBar].
  const ShiftStatusBar({
    super.key,
    required this.shiftLabel,
    required this.terminalId,
  });

  /// Active cashier shift label (e.g. `SHIFT PAGI • KASIR 01`).
  final String shiftLabel;

  /// POS terminal code (e.g. `#ID-JKT-098`).
  final String terminalId;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return KasirSectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      borderRadius: 14,
      child: Row(
        children: [
          KasirTintedIcon(
            icon: Icons.storefront_rounded,
            color: p.inflow,
            padding: 9,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: p.inflow,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Text(
                      shiftLabel,
                      style: AppTypography.monoStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                        useGoogleFonts: useFonts,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  'TERMINAL ID $terminalId',
                  style: AppTypography.monoStyle(
                    color: p.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    useGoogleFonts: useFonts,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
