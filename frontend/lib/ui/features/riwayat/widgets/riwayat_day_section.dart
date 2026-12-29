import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Day group header stacking date label above daily net Rupiah recap.
class RiwayatDaySection extends StatelessWidget {
  /// Creates a [RiwayatDaySection].
  const RiwayatDaySection({
    super.key,
    required this.group,
  });

  /// Grouped ledger summary for a single WIB day.
  final TransactionDayGroup group;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final isPositive = group.netTotalIdr >= 0;
    final signPrefix = group.netTotalIdr > 0
        ? '+ '
        : (group.netTotalIdr < 0 ? '- ' : '');
    final formattedNet =
        '$signPrefix${CurrencyFormatter.formatIdr(group.netTotalIdr.abs()).toUpperCase()}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            group.label,
            style: AppTypography.monoStyle(
              color: p.textMuted,
              fontSize: 12,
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
                formattedNet,
                style: AppTypography.monoStyle(
                  color: isPositive ? p.inflow : p.outflow,
                  fontSize: 15,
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
