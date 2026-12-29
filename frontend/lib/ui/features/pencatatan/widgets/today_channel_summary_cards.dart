import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';

/// Vertical summary block stacking `KAS TUNAI` cleanly above `QRIS STATIS`.
class TodayChannelSummaryCards extends StatelessWidget {
  /// Creates a [TodayChannelSummaryCards].
  const TodayChannelSummaryCards({
    super.key,
    required this.summary,
  });

  /// Aggregated daily shift totals.
  final PencatatanSummary summary;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return KasirSectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'RINGKASAN INPUT HARI INI',
                style: AppTypography.monoStyle(
                  color: p.textMuted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                  useGoogleFonts: useFonts,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.primaryAction.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${summary.todayTxCount} Transaksi',
                  style: AppTypography.monoStyle(
                    color: p.primaryAction,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    useGoogleFonts: useFonts,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _ChannelTile(
            icon: Icons.payments_rounded,
            accentColor: p.inflow,
            title: 'KAS TUNAI',
            amountIdr: summary.cashInTotalIdr,
            subtitle: '+${summary.cashInCount} Catatan',
          ),
          const SizedBox(height: 10),
          _ChannelTile(
            icon: Icons.qr_code_2_rounded,
            accentColor: p.primaryAction,
            title: 'QRIS STATIS',
            amountIdr: summary.qrisInTotalIdr,
            subtitle: '+${summary.qrisInCount} Verifikasi',
          ),
        ],
      ),
    );
  }
}

class _ChannelTile extends StatelessWidget {
  const _ChannelTile({
    required this.icon,
    required this.accentColor,
    required this.title,
    required this.amountIdr,
    required this.subtitle,
  });

  final IconData icon;
  final Color accentColor;
  final String title;
  final int amountIdr;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              KasirTintedIcon(
                icon: icon,
                color: accentColor,
                size: 17,
                padding: 6,
                borderRadius: 8,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.monoStyle(
                    color: p.textMuted,
                    fontSize: 12.5,
                    useGoogleFonts: useFonts,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyFormatter.formatIdr(amountIdr),
                style: AppTypography.monoStyle(
                  color: p.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  useGoogleFonts: useFonts,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: AppTypography.monoStyle(
              color: accentColor,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              useGoogleFonts: useFonts,
            ),
          ),
        ],
      ),
    );
  }
}
