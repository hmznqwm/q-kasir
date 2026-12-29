import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/view_models/riwayat_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/widgets/qris_proof_modal.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/widgets/riwayat_day_section.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/widgets/riwayat_filter_panel.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/widgets/riwayat_transaction_tile.dart';

/// Ledger history, filtering, QRIS proof inspection, and SHA-256 audit screen.
class RiwayatScreen extends StatefulWidget {
  /// Creates a [RiwayatScreen].
  const RiwayatScreen({
    super.key,
    required this.viewModel,
    this.proofImageBuilder,
  });

  /// Riwayat state notifier.
  final RiwayatViewModel viewModel;

  /// Optional custom image builder passed into [QrisProofModal] during tests.
  final ProofImageBuilder? proofImageBuilder;

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.viewModel.query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;
        final page = vm.page;

        if (vm.isLoading && page == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (page == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.storage_outlined, size: 36, color: p.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    vm.errorMessage ?? 'Riwayat transaksi belum tersedia.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: p.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () => vm.load(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('MUAT ULANG'),
                  ),
                ],
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () => vm.load(silent: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'RIWAYAT TRANSAKSI',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${vm.totalCount} CATATAN TERSIMPAN',
                  style: AppTypography.monoStyle(
                    color: p.textMuted,
                    fontSize: 12.5,
                    useGoogleFonts: useFonts,
                  ),
                ),
                const SizedBox(height: 14),
                RiwayatFilterPanel(
                  searchController: _searchController,
                  selectedRange: vm.range,
                  selectedCategory: vm.category,
                  customRange: vm.customRange,
                  onQueryChanged: (value) => vm.setQuery(value),
                  onSelectRange: (range) => vm.setRange(range),
                  onPickCustomDateRange: () => _pickCustomRange(context),
                  onSelectCategory: (cat) => vm.setCategory(cat),
                ),
                if (vm.errorMessage != null) ...[
                  const SizedBox(height: 12),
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
                      vm.errorMessage!,
                      style: TextStyle(
                        color: p.outflowOnContainer,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (vm.groups.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: p.surfaceLow,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.outline),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 32,
                          color: p.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Tidak ada transaksi untuk filter ini.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.textMuted, fontSize: 13.5),
                        ),
                      ],
                    ),
                  )
                else
                  for (final group in vm.groups) ...[
                    RiwayatDaySection(group: group),
                    const SizedBox(height: 8),
                    for (final item in group.items) ...[
                      RiwayatTransactionTile(
                        transaction: item,
                        onTapProof: item.hasProof
                            ? () => _openProofModal(context, item)
                            : null,
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickCustomRange(BuildContext context) async {
    final now = DateTime.now();
    final initial = widget.viewModel.customRange ??
        DateTimeRange(
          start: now.subtract(const Duration(days: 6)),
          end: now,
        );
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      initialDateRange: initial,
    );
    if (picked != null) {
      await widget.viewModel.setRange(
        HistoryRange.custom,
        pickedRange: picked,
      );
    }
  }

  Future<void> _openProofModal(
    BuildContext context,
    CashflowTransaction item,
  ) async {
    final url = widget.viewModel.buildProofImageUrl(item);
    await showDialog<void>(
      context: context,
      builder: (_) => QrisProofModal(
        transaction: item,
        proofImageUrl: url,
        proofImageBuilder: widget.proofImageBuilder,
      ),
    );
  }
}
