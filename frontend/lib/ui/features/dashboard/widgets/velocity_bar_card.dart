import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';

/// Full-width transaction velocity banner in friendly KasirKu Emerald gradient.
class VelocityBarCard extends StatelessWidget {
  /// Creates a [VelocityBarCard].
  const VelocityBarCard({
    super.key,
    required this.todayTxCount,
    required this.todayAverageIdr,
  });

  /// Number of inflow transactions recorded today.
  final int todayTxCount;

  /// Mean inflow transaction value in Rupiah.
  final int todayAverageIdr;

  @override
  Widget build(BuildContext context) {
    final useFonts = context.useGoogleFonts;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return KasirSectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      glowColor: const Color(0xFF059669),
      gradient: LinearGradient(
        colors: isDark
            ? const [Color(0xFF065F46), Color(0xFF064E3B)]
            : const [Color(0xFF059669), Color(0xFF047857)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Row(
        children: [
          const KasirTintedIcon(
            icon: Icons.receipt_long_rounded,
            color: Colors.white,
            iconColor: Colors.white,
            backgroundAlpha: 0.18,
            padding: 9,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$todayTxCount TRANSAKSI HARI INI',
                  style: AppTypography.monoStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 13,
                    letterSpacing: 0.1,
                    useGoogleFonts: useFonts,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'RATA-RATA: ${CurrencyFormatter.formatIdr(todayAverageIdr)}',
                      style: AppTypography.monoStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                        useGoogleFonts: useFonts,
                      ),
                    ),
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
