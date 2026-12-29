import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/date_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Ledger history tile stacking metadata above Rupiah nominal in KasirKu style.
class RiwayatTransactionTile extends StatelessWidget {
  /// Creates a [RiwayatTransactionTile].
  const RiwayatTransactionTile({
    super.key,
    required this.transaction,
    this.onTapProof,
  });

  /// Immutable transaction row.
  final CashflowTransaction transaction;

  /// Invoked when `[BUKTI]` is tapped on a QRIS proof entry.
  final VoidCallback? onTapProof;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final isInflow = transaction.direction == TransactionDirection.inflow;
    final channelLabel = transaction.method == PaymentMethod.qris
        ? 'QRIS'
        : (isInflow ? 'CASH' : 'KAS');
    final typeBadge = '${isInflow ? "IN" : "OUT"} • $channelLabel';
    final amountSign = isInflow ? '+' : '-';
    final amountText =
        '$amountSign ${CurrencyFormatter.formatIdr(transaction.amountIdr)}';
    final timeText = DateFormatter.formatTimeWib(transaction.occurredAt);
    final accent = isInflow ? p.inflow : p.outflow;

    return KasirSectionCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 14,
      onTap: transaction.hasProof ? onTapProof : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isInflow ? p.inflowBg : p.outflowBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  typeBadge,
                  style: AppTypography.monoStyle(
                    color: accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    useGoogleFonts: useFonts,
                  ),
                ),
              ),
              if (transaction.hasProof)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.primaryAction.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: p.primaryAction.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.photo_outlined,
                        size: 13,
                        color: p.primaryAction,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'BUKTI',
                        style: AppTypography.monoStyle(
                          color: p.primaryAction,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          useGoogleFonts: useFonts,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            transaction.title,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              decoration:
                  transaction.isVoided ? TextDecoration.lineThrough : null,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$timeText  ID: ${transaction.txCode}',
            style: AppTypography.monoStyle(
              color: p.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
              useGoogleFonts: useFonts,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                amountText,
                style: AppTypography.monoStyle(
                  color: isInflow ? p.inflow : p.outflow,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  useGoogleFonts: useFonts,
                ),
              ),
              Text(
                transaction.status,
                style: AppTypography.monoStyle(
                  color: transaction.isVoided ? p.outflow : p.textMuted,
                  fontSize: 11.5,
                  useGoogleFonts: useFonts,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
