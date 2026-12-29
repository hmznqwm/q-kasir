import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/date_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/adaptive_kv_block.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';

/// Confirmation dialog matching Stitch `Sukses Tarik Uang` + copyable `STRUK` modal.
class SuksesTarikUangDialog extends StatelessWidget {
  /// Creates a [SuksesTarikUangDialog].
  const SuksesTarikUangDialog({
    super.key,
    required this.receipt,
    required this.category,
    required this.onBackToDashboard,
    required this.onOpenRiwayat,
  });

  /// Persisted withdrawal receipt from local SQLite storage.
  final WithdrawalReceipt receipt;

  /// Category chosen by the cashier.
  final WithdrawalCategory category;

  /// Callback returning to the Dashboard tab.
  final VoidCallback onBackToDashboard;

  /// Callback navigating directly to the Riwayat tab.
  final VoidCallback onOpenRiwayat;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final tx = receipt.transaction;
    final sourceLabel = tx.method == PaymentMethod.qris ? 'QRIS' : 'CASH';
    final noteDisplay =
        tx.note.trim().isNotEmpty ? tx.note.trim() : tx.title;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: p.surfaceLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.outline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  KasirTintedIcon(
                    icon: Icons.check_circle_rounded,
                    color: p.inflow,
                    size: 18,
                    padding: 6,
                    borderRadius: 9,
                  ),
                  Text(
                    'PENARIKAN SALDO SUKSES',
                    style: AppTypography.monoStyle(
                      color: p.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      useGoogleFonts: useFonts,
                    ),
                  ),
                  Text(
                    '#TX-OUT',
                    style: AppTypography.monoStyle(
                      color: p.textMuted,
                      fontSize: 11.5,
                      useGoogleFonts: useFonts,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.outline),
                ),
                child: Column(
                  children: [
                    Text(
                      'PENGELUARAN DIBUKUKAN',
                      style: AppTypography.monoStyle(
                        color: p.textMuted,
                        fontSize: 11,
                        letterSpacing: 0.5,
                        useGoogleFonts: useFonts,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        CurrencyFormatter.formatSignedIdr(
                          -receipt.withdrawnAmountIdr,
                        ),
                        style: AppTypography.monoStyle(
                          color: p.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          useGoogleFonts: useFonts,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'TERPOTONG DARI $sourceLabel',
                      style: AppTypography.monoStyle(
                        color: p.outflow,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        useGoogleFonts: useFonts,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AdaptiveKvBlock(
                label: 'ID TRANSAKSI',
                value: tx.txCode,
                valueFontSize: 13,
              ),
              const SizedBox(height: 10),
              AdaptiveKvBlock(
                label: 'WAKTU CATAT',
                value: '${DateFormatter.formatTimeWib(tx.occurredAt)} WIB',
                valueFontSize: 13,
              ),
              const SizedBox(height: 10),
              AdaptiveKvBlock(
                label: 'SUMBER SALDO',
                value: sourceLabel,
                valueFontSize: 13,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: AdaptiveKvBlock(
                  label: 'KETERANGAN / ITEM',
                  value: noteDisplay,
                  valueFontSize: 13.5,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.inflowBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.inflow.withValues(alpha: 0.35)),
                ),
                child: AdaptiveKvBlock(
                  label: 'SISA SALDO SEKARANG',
                  value: CurrencyFormatter.formatIdr(
                    receipt.remainingDrawerCashIdr,
                  ),
                  subtitle: 'Saldo $sourceLabel',
                  valueColor: p.inflowOnContainer,
                  valueFontSize: 22,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: onBackToDashboard,
                  child: const Text('KEMBALI KE DASHBOARD'),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _showStrukModal(context, noteDisplay),
                    icon: const Icon(Icons.receipt_outlined, size: 17),
                    label: const Text('STRUK'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onOpenRiwayat,
                    icon: const Icon(Icons.history_rounded, size: 17),
                    label: const Text('RIWAYAT'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showStrukModal(BuildContext context, String noteDisplay) async {
    final tx = receipt.transaction;
    final p = context.palette;
    final sourceLabel = tx.method == PaymentMethod.qris ? 'QRIS' : 'CASH';

    final strukText = <String>[
      '==============================',
      '         Q-KASIR POS',
      '       BUKTI TARIK UANG',
      '==============================',
      'ID      : ${tx.txCode}',
      'WAKTU   : ${DateFormatter.formatTimeWib(tx.occurredAt)} WIB',
      'SUMBER  : $sourceLabel',
      'CATATAN : $noteDisplay',
      '------------------------------',
      'SALDO AWAL: ${CurrencyFormatter.formatIdr(receipt.previousDrawerCashIdr)}',
      'DITARIK   : - ${CurrencyFormatter.formatIdr(receipt.withdrawnAmountIdr)}',
      'SISA SALDO: ${CurrencyFormatter.formatIdr(receipt.remainingDrawerCashIdr)}',
      '==============================',
    ].join('\n');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('STRUK TARIK UANG'),
          content: SingleChildScrollView(
            child: SelectableText(
              strukText,
              style: AppTypography.technicalMonoStyle(
                color: p.textPrimary,
                fontSize: 12,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: strukText));
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Struk disalin ke clipboard.'),
                    ),
                  );
                }
              },
              child: const Text('SALIN STRUK'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('TUTUP'),
            ),
          ],
        );
      },
    );
  }
}
