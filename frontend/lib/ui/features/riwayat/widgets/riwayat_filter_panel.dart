import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Search bar, Wrap date chips, and category tabs for Riwayat Kas.
class RiwayatFilterPanel extends StatelessWidget {
  /// Creates a [RiwayatFilterPanel].
  const RiwayatFilterPanel({
    super.key,
    required this.searchController,
    required this.selectedRange,
    required this.selectedCategory,
    required this.onQueryChanged,
    required this.onSelectRange,
    required this.onPickCustomDateRange,
    required this.onSelectCategory,
    this.customRange,
  });

  /// Controller backing the search text input.
  final TextEditingController searchController;

  /// Active date range selection.
  final HistoryRange selectedRange;

  /// Active category filter tab.
  final HistoryCategoryFilter selectedCategory;

  /// Active custom calendar range if `selectedRange == HistoryRange.custom`.
  final DateTimeRange? customRange;

  /// Called when the search text changes.
  final ValueChanged<String> onQueryChanged;

  /// Called when `HARI INI`, `7 HARI`, or `SEMUA` date preset is tapped.
  final ValueChanged<HistoryRange> onSelectRange;

  /// Called when `PILIH TANGGAL` is tapped.
  final VoidCallback onPickCustomDateRange;

  /// Called when one of `SEMUA`, `CASH`, `QRIS`, or `TARIK` is tapped.
  final ValueChanged<HistoryCategoryFilter> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: searchController,
          onChanged: onQueryChanged,
          decoration: InputDecoration(
            hintText: 'Cari nominal atau ID transaksi...',
            prefixIcon: Icon(Icons.search_rounded, size: 20, color: p.textMuted),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: p.textMuted),
                    onPressed: () {
                      searchController.clear();
                      onQueryChanged('');
                    },
                    tooltip: 'Hapus pencarian',
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _DateRangeChip(
                label: 'HARI INI',
                selected: selectedRange == HistoryRange.today,
                onTap: () => onSelectRange(HistoryRange.today),
              ),
              const SizedBox(width: 8),
              _DateRangeChip(
                label: '7 HARI',
                selected: selectedRange == HistoryRange.week,
                onTap: () => onSelectRange(HistoryRange.week),
              ),
              const SizedBox(width: 8),
              _DateRangeChip(
                label: _customChipLabel(),
                selected: selectedRange == HistoryRange.custom,
                onTap: onPickCustomDateRange,
              ),
              const SizedBox(width: 8),
              _DateRangeChip(
                label: 'SEMUA TANGGAL',
                selected: selectedRange == HistoryRange.all,
                onTap: () => onSelectRange(HistoryRange.all),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.surfaceHigh,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.outline),
          ),
          child: Row(
            children: HistoryCategoryFilter.values.map((filter) {
              final selected = selectedCategory == filter;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Material(
                    color: selected ? p.primaryAction : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => onSelectCategory(filter),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              filter.label,
                              maxLines: 1,
                              softWrap: false,
                              style: AppTypography.monoStyle(
                                color: selected
                                    ? p.onPrimaryAction
                                    : p.textMuted,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                useGoogleFonts: useFonts,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  String _customChipLabel() {
    if (selectedRange == HistoryRange.custom && customRange != null) {
      final start = '${customRange!.start.day}/${customRange!.start.month}';
      final end = '${customRange!.end.day}/${customRange!.end.month}';
      return '$start - $end';
    }
    return 'PILIH TANGGAL';
  }
}

class _DateRangeChip extends StatelessWidget {
  const _DateRangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return Material(
      color: selected ? p.primaryAction : p.surfaceLow,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? p.primaryAction : p.outline,
            ),
          ),
          child: Text(
            label,
            softWrap: false,
            style: AppTypography.monoStyle(
              color: selected ? p.onPrimaryAction : p.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              useGoogleFonts: useFonts,
            ),
          ),
        ),
      ),
    );
  }
}
