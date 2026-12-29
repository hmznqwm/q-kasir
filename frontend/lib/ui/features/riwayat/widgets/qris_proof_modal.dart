import 'dart:io';

import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/date_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/adaptive_kv_block.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Builder override allowing widget tests to stub proof photos cleanly.
typedef ProofImageBuilder = Widget Function(BuildContext context, String url);

/// Dialog displaying QRIS settlement metadata (`REF`, `NSPN`) and local proof photo.
class QrisProofModal extends StatelessWidget {
  /// Creates a [QrisProofModal].
  const QrisProofModal({
    super.key,
    required this.transaction,
    this.proofImageUrl,
    this.proofImageBuilder,
  });

  /// QRIS transaction associated with the attached proof.
  final CashflowTransaction transaction;

  /// Resolved local file path pointing to the stored proof image.
  final String? proofImageUrl;

  /// Optional custom builder overriding local file image rendering for widget tests.
  final ProofImageBuilder? proofImageBuilder;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final isQris = transaction.method == PaymentMethod.qris;
    final isInflow = transaction.direction == TransactionDirection.inflow;
    final accent = isInflow ? p.inflow : p.outflow;
    final modalTitle = isQris ? 'BUKTI BAYAR QRIS' : 'BUKTI TRANSAKSI';
    final refCode = (transaction.qrisRef != null &&
            transaction.qrisRef!.trim().isNotEmpty)
        ? transaction.qrisRef!
        : transaction.txCode;
    final nspnCode = (transaction.qrisNspn != null &&
            transaction.qrisNspn!.trim().isNotEmpty)
        ? transaction.qrisNspn!
        : '-';
    final sizeBytes = transaction.proofSizeBytes;
    final sizeLabel = (sizeBytes != null && sizeBytes > 0)
        ? '${(sizeBytes / 1024).toStringAsFixed(1)} KB'
        : null;

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: p.surfaceLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.outline),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      isQris ? Icons.qr_code_2_rounded : Icons.receipt_long_rounded,
                      size: 20,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      modalTitle,
                      style: AppTypography.monoStyle(
                        color: p.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        useGoogleFonts: useFonts,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: p.textMuted),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.outline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              transaction.title,
                              style: TextStyle(
                                color: p.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                CurrencyFormatter.formatSignedIdr(
                                  isInflow
                                      ? transaction.amountIdr
                                      : -transaction.amountIdr,
                                ),
                                style: AppTypography.monoStyle(
                                  color: accent,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  useGoogleFonts: useFonts,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(
                          minHeight: 140,
                          maxHeight: 240,
                        ),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.outline),
                        ),
                        child: _buildProofVisual(context),
                      ),
                      if (sizeLabel != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          'Ukuran bukti: $sizeLabel • Ketuk foto untuk perbesar',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.textMuted, fontSize: 11.5),
                        ),
                      ],
                      const SizedBox(height: 12),
                      if (isQris) ...[
                        AdaptiveKvBlock(
                          label: 'REF',
                          value: refCode,
                          valueFontSize: 13.5,
                        ),
                        const SizedBox(height: 10),
                        AdaptiveKvBlock(
                          label: 'NSPN',
                          value: nspnCode,
                          valueFontSize: 13.5,
                        ),
                        const SizedBox(height: 10),
                      ] else ...[
                        AdaptiveKvBlock(
                          label: 'METODE',
                          value:
                              '${transaction.method.apiValue} • ${transaction.status}',
                          valueFontSize: 13.5,
                        ),
                        const SizedBox(height: 10),
                      ],
                      AdaptiveKvBlock(
                        label: 'KODE TRANSAKSI & WAKTU',
                        value:
                            '${transaction.txCode} • ${DateFormatter.formatTimeWib(transaction.occurredAt)} WIB',
                        valueFontSize: 13,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('TUTUP'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProofVisual(BuildContext context) {
    final path = (proofImageUrl != null && proofImageUrl!.isNotEmpty)
        ? proofImageUrl
        : transaction.proofUrl;
    if (proofImageBuilder != null) {
      return Center(child: proofImageBuilder!(context, path ?? ''));
    }
    if (path != null && path.isNotEmpty) {
      final file = File(path);
      if (file.existsSync()) {
        return GestureDetector(
          onTap: () => _openFullScreenZoom(context, file),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.file(
              file,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => _FallbackProofCard(
                originalName: transaction.proofOriginalName ?? 'Bukti Transaksi',
              ),
            ),
          ),
        );
      }
    }
    return _FallbackProofCard(
      originalName: transaction.proofOriginalName ?? 'Bukti Transaksi',
    );
  }

  Future<void> _openFullScreenZoom(BuildContext context, File file) async {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (zoomContext) {
        return Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  maxScale: 5.0,
                  child: Image.file(file, fit: BoxFit.contain),
                ),
              ),
              Positioned(
                top: 16,
                right: 16,
                child: SafeArea(
                  child: IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black54,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => Navigator.of(zoomContext).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Tutup',
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FallbackProofCard extends StatelessWidget {
  const _FallbackProofCard({required this.originalName});

  final String originalName;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.verified_outlined, size: 32, color: p.inflow),
          const SizedBox(height: 8),
          Text(
            originalName,
            textAlign: TextAlign.center,
            style: AppTypography.monoStyle(
              color: p.textPrimary,
              fontSize: 12,
              useGoogleFonts: useFonts,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Struk QRIS tersimpan di memori perangkat',
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
