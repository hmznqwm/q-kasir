import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';

/// Stacked full-width cards displaying `SALDO QRIS (BANK)` above `TOTAL OMZET AWAL`.
///
/// Stacking these vertically avoids side-by-side wrapping/overflow when balances
/// grow into hundreds of millions or trillions.
class MetricSummaryStack extends StatelessWidget {
  /// Creates a [MetricSummaryStack].
  const MetricSummaryStack({
    super.key,
    required this.qrisBalanceIdr,
    required this.weeklyGrossRevenueIdr,
  });

  /// Accumulated QRIS merchant balance in Rupiah.
  final int qrisBalanceIdr;

  /// Cumulative 7-day gross inflow revenue in Rupiah.
  final int weeklyGrossRevenueIdr;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MetricCard(
          icon: Icons.qr_code_2_rounded,
          accentColor: p.inflow,
          label: 'SALDO QRIS (BANK)',
          valueText: CurrencyFormatter.formatIdr(qrisBalanceIdr),
        ),
        const SizedBox(height: 12),
        _MetricCard(
          icon: Icons.trending_up_rounded,
          accentColor: p.primaryAction,
          label: 'TOTAL OMZET AWAL',
          valueText: CurrencyFormatter.formatIdr(weeklyGrossRevenueIdr),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.accentColor,
    required this.label,
    required this.valueText,
  });

  final IconData icon;
  final Color accentColor;
  final String label;
  final String valueText;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return KasirSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KasirTintedIcon(icon: icon, color: accentColor, size: 19),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.monoStyle(
                    color: p.textMuted,
                    fontSize: 13,
                    letterSpacing: 0.1,
                    useGoogleFonts: useFonts,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                valueText,
                style: AppTypography.monoStyle(
                  color: p.textPrimary,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  useGoogleFonts: useFonts,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
