import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';

/// Primary hero card showing physical cash drawer balance.
class HeroDrawerCashCard extends StatelessWidget {
  /// Creates a [HeroDrawerCashCard].
  const HeroDrawerCashCard({
    super.key,
    required this.drawerCashIdr,
  });

  /// Physical cash balance inside the drawer (`SALDO LACI`).
  final int drawerCashIdr;

  @override
  Widget build(BuildContext context) {
    final useFonts = context.useGoogleFonts;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return KasirSectionCard(
      padding: const EdgeInsets.all(18),
      glowColor: const Color(0xFF2563EB),
      gradient: LinearGradient(
        colors: isDark
            ? const [Color(0xFF1E40AF), Color(0xFF1E3A8A)]
            : const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const KasirTintedIcon(
                icon: Icons.point_of_sale_rounded,
                color: Colors.white,
                iconColor: Colors.white,
                backgroundAlpha: 0.18,
                size: 19,
                padding: 7,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'SISA KAS FISIK (LACI)',
                  style: AppTypography.monoStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 13,
                    letterSpacing: 0.2,
                    useGoogleFonts: useFonts,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyFormatter.formatIdr(drawerCashIdr),
                style: AppTypography.monoStyle(
                  color: Colors.white,
                  fontSize: 34,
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
