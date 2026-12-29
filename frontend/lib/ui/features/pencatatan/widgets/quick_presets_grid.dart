import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';

/// Responsive 1-tap quick preset grid (`1` col `< 360px`, `2` cols `>= 360px`).
class QuickPresetsGrid extends StatelessWidget {
  /// Creates a [QuickPresetsGrid].
  const QuickPresetsGrid({
    super.key,
    required this.presets,
    required this.isBusy,
    required this.onSelectPreset,
  });

  /// Configured preset shortcuts.
  final List<QuickPreset> presets;

  /// Disables taps while a transaction submission is in progress.
  final bool isBusy;

  /// Called immediately upon tapping a preset card.
  final ValueChanged<QuickPreset> onSelectPreset;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const KasirTintedIcon(
              icon: Icons.bolt_rounded,
              color: Color(0xFFF59E0B),
              size: 16,
              padding: 6,
              borderRadius: 8,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'PRESETS INPUT CEPAT',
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
        if (presets.isEmpty)
          KasirSectionCard(
            padding: const EdgeInsets.all(14),
            borderRadius: 14,
            child: Text(
              'Belum ada preset cepat tersimpan.',
              style: TextStyle(color: p.textMuted, fontSize: 13.5),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 360) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < presets.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _PresetButtonCard(
                        preset: presets[i],
                        isBusy: isBusy,
                        onTap: () => onSelectPreset(presets[i]),
                      ),
                    ],
                  ],
                );
              }

              final rows = <Widget>[];
              for (var i = 0; i < presets.length; i += 2) {
                final first = presets[i];
                final second = i + 1 < presets.length ? presets[i + 1] : null;
                rows.add(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _PresetButtonCard(
                          preset: first,
                          isBusy: isBusy,
                          onTap: () => onSelectPreset(first),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: second == null
                            ? const SizedBox.shrink()
                            : _PresetButtonCard(
                                preset: second,
                                isBusy: isBusy,
                                onTap: () => onSelectPreset(second),
                              ),
                      ),
                    ],
                  ),
                );
                if (i + 2 < presets.length) {
                  rows.add(const SizedBox(height: 10));
                }
              }
              return Column(children: rows);
            },
          ),
      ],
    );
  }
}

class _PresetButtonCard extends StatelessWidget {
  const _PresetButtonCard({
    required this.preset,
    required this.isBusy,
    required this.onTap,
  });

  final QuickPreset preset;
  final bool isBusy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return KasirSectionCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 14,
      onTap: isBusy ? null : onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: p.inflowBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                CurrencyFormatter.formatSignedIdr(preset.amountIdr),
                style: AppTypography.monoStyle(
                  color: p.inflowOnContainer,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  useGoogleFonts: useFonts,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            preset.label,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
