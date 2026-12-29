import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/view_models/pencatatan_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/widgets/input_transaksi_sheet.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/widgets/session_transaction_tile.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/widgets/today_channel_summary_cards.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/widgets/qris_proof_modal.dart';

/// Cashier quick-entry & daily channel breakdown screen matching Stitch Pencatatan.
class PencatatanScreen extends StatelessWidget {
  /// Creates a [PencatatanScreen].
  const PencatatanScreen({
    super.key,
    required this.viewModel,
    this.proofImageBuilder,
  });

  /// Pencatatan state notifier.
  final PencatatanViewModel viewModel;

  /// Optional custom image builder passed into [QrisProofModal] during tests.
  final ProofImageBuilder? proofImageBuilder;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return AnimatedBuilder(
      animation: viewModel,
      builder: (context, _) {
        final summary = viewModel.summary;

        if (viewModel.isLoading && summary == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (summary == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.storage_outlined, size: 36, color: p.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    viewModel.errorMessage ?? 'Data pencatatan belum tersedia.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () => viewModel.load(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('MUAT ULANG'),
                  ),
                ],
              ),
            ),
          );
        }

        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => viewModel.load(silent: true),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (viewModel.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.outflowBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: p.outflow.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            viewModel.errorMessage!,
                            style: TextStyle(
                              color: p.outflowOnContainer,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      TodayChannelSummaryCards(summary: summary),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 17,
                            color: p.primaryAction,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'CATATAN TERAKHIR SESI INI',
                              style: AppTypography.monoStyle(
                                color: p.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                useGoogleFonts: useFonts,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (summary.recentTransactions.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: p.surfaceLow,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.outline),
                          ),
                          child: Text(
                            'Belum ada catatan transaksi pada sesi hari ini.',
                            style: TextStyle(color: p.textMuted, fontSize: 13.5),
                          ),
                        )
                      else
                        for (var i = 0;
                            i < summary.recentTransactions.length;
                            i++) ...[
                          if (i > 0) const SizedBox(height: 10),
                          SessionTransactionTile(
                            transaction: summary.recentTransactions[i],
                            onTapProof: summary.recentTransactions[i].hasProof
                                ? () => _openProofModal(
                                      context,
                                      summary.recentTransactions[i],
                                    )
                                : null,
                          ),
                        ],
                    ],
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: BoxDecoration(
                color: p.surfaceLow,
                border: Border(
                  top: BorderSide(color: p.outline),
                ),
              ),
              child: SizedBox(
                height: 50,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _openInputSheet(context, summary),
                  icon: const Icon(Icons.add_rounded, size: 22),
                  label: const Text('TAMBAH TRANSAKSI'),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openInputSheet(
    BuildContext context,
    PencatatanSummary summary,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: SingleChildScrollView(
              child: InputTransaksiSheet(
                drawerCashIdr: summary.drawerCashIdr,
                qrisBalanceIdr: summary.qrisBalanceIdr,
                onPickProof: viewModel.pickProofImage,
                onCaptureProof: viewModel.captureProofImage,
                onClose: () => Navigator.of(sheetContext).pop(),
                onSubmit: ({
                  required direction,
                  required method,
                  required amountIdr,
                  required title,
                  required note,
                  required attachProof,
                  proofFile,
                }) async {
                  final created = await viewModel.submitManualTransaction(
                    direction: direction,
                    method: method,
                    amountIdr: amountIdr,
                    title: title,
                    note: note,
                    attachProof: attachProof,
                    proofFile: proofFile,
                  );
                  if (created != null && sheetContext.mounted) {
                    Navigator.of(sheetContext).pop();
                    return true;
                  }
                  return false;
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openProofModal(
    BuildContext context,
    CashflowTransaction item,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => QrisProofModal(
        transaction: item,
        proofImageUrl: item.proofUrl,
        proofImageBuilder: proofImageBuilder,
      ),
    );
  }
}
