import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Displays live SHA-256 ledger chain status stacked vertically to avoid overflow.
class IntegrityHashFooter extends StatelessWidget {
  /// Creates an [IntegrityHashFooter].
  const IntegrityHashFooter({
    super.key,
    required this.integrity,
  });

  /// Hash verification payload computed by the local SQLite audit chain.
  final IntegrityStatus integrity;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;
    final shortHash = integrity.latestHash.length > 10
        ? integrity.latestHash.substring(0, 10)
        : integrity.latestHash;

    final statusLine = integrity.valid
        ? 'VALID • ${integrity.checkedCount} CATATAN • #$shortHash'
        : 'TIDAK VALID • RANTAI TERPUTUS (${integrity.brokenTxCode ?? "AUDIT"})';

    return KasirSectionCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 14,
      backgroundColor: integrity.valid ? p.surfaceLow : p.outflowBg,
      borderColor: integrity.valid ? p.outline : p.outflow,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KasirTintedIcon(
            icon: integrity.valid
                ? Icons.verified_user_rounded
                : Icons.gpp_bad_rounded,
            color: integrity.valid ? p.inflow : p.outflowOnContainer,
            size: 18,
            padding: 7,
            borderRadius: 9,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INTEGRITAS HASH SHA-256',
                  style: AppTypography.monoStyle(
                    color: integrity.valid ? p.textMuted : p.outflowOnContainer,
                    fontSize: 12,
                    useGoogleFonts: useFonts,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  statusLine,
                  style: AppTypography.monoStyle(
                    color: integrity.valid ? p.inflow : p.outflowOnContainer,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    useGoogleFonts: useFonts,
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
