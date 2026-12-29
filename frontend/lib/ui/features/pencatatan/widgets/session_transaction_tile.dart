import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/date_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/core/widgets/status_badge.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Session transaction row stacking identity details above amount & status badge.
class SessionTransactionTile extends StatelessWidget {
  /// Creates a [SessionTransactionTile].
  const SessionTransactionTile({
    super.key,
    required this.transaction,
    this.onTapProof,
  });

  /// Immutable transaction row to display.
  final CashflowTransaction transaction;

  /// Optional tap handler invoked when this entry has an attached proof photo.
  final VoidCallback? onTapProof;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final isInflow = transaction.direction == TransactionDirection.inflow;
    final isQris = transaction.method == PaymentMethod.qris;
    final amountPrefix = isInflow ? '+' : '-';
    final amountText =
        '$amountPrefix ${CurrencyFormatter.formatIdr(transaction.amountIdr)}';
    final methodLabel = isQris ? 'QRIS' : 'TUNAI';
    final subChannel = transaction.hasProof ? 'BUKTI OK' : 'TUNAI KASIR';
    final timeStr = DateFormatter.formatTimeWib(transaction.occurredAt);
    final iconAccent = isInflow ? (isQris ? p.primaryAction : p.inflow) : p.outflow;

    final badgeBg = transaction.isVoided
        ? p.surfaceHigh
        : (isInflow ? p.inflowBg : p.outflowBg);
    final badgeText = transaction.isVoided
        ? p.textMuted
        : (isInflow ? p.inflowOnContainer : p.outflowOnContainer);

    return KasirSectionCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 14,
      onTap: transaction.hasProof ? onTapProof : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KasirTintedIcon(
                icon: isQris ? Icons.qr_code_2_rounded : Icons.payments_rounded,
                color: iconAccent,
                padding: 9,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: iconAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            methodLabel,
                            style: AppTypography.monoStyle(
                              color: iconAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              useGoogleFonts: useFonts,
                            ),
                          ),
                        ),
                        Text(
                          transaction.title,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            decoration: transaction.isVoided
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$timeStr • $subChannel',
                      style: AppTypography.monoStyle(
                        color: transaction.hasProof ? p.inflow : p.textMuted,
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
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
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
              StatusBadge(
                label: transaction.status,
                backgroundColor: badgeBg,
                textColor: badgeText,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
