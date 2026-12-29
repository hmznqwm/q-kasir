import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/thousands_separator_input_formatter.dart';
import 'package:quick_cashflow_ledger/core/widgets/adaptive_kv_block.dart';
import 'package:quick_cashflow_ledger/core/widgets/kasir_section_card.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/tarik_uang/view_models/tarik_uang_view_model.dart';

/// Modal bottom sheet for withdrawing `CASH` or `QRIS` balance cleanly.
class TarikUangSheet extends StatefulWidget {
  /// Creates a [TarikUangSheet].
  const TarikUangSheet({
    super.key,
    required this.viewModel,
    required this.onSubmitted,
    this.onCancel,
  });

  /// Tarik Uang state notifier.
  final TarikUangViewModel viewModel;

  /// Invoked with [WithdrawalReceipt] once local SQLite withdrawal succeeds.
  final ValueChanged<WithdrawalReceipt> onSubmitted;

  /// Optional cancel callback (defaults to `Navigator.maybePop`).
  final VoidCallback? onCancel;

  @override
  State<TarikUangSheet> createState() => _TarikUangSheetState();
}

class _TarikUangSheetState extends State<TarikUangSheet> {
  late final TextEditingController _amountController;

  @override
  void initState() {
    super.initState();
    final initialAmount = widget.viewModel.amountIdr;
    _amountController = TextEditingController(
      text: initialAmount == 0
          ? ''
          : CurrencyFormatter.formatThousands(initialAmount),
    );
    widget.viewModel.addListener(_syncAmountText);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_syncAmountText);
    _amountController.dispose();
    super.dispose();
  }

  void _syncAmountText() {
    final target = widget.viewModel.amountIdr == 0
        ? ''
        : CurrencyFormatter.formatThousands(widget.viewModel.amountIdr);
    if (_amountController.text != target) {
      _amountController.value = TextEditingValue(
        text: target,
        selection: TextSelection.collapsed(offset: target.length),
      );
    }
  }

  Future<void> _submit() async {
    final receipt = await widget.viewModel.submit();
    if (receipt != null && mounted) {
      widget.onSubmitted(receipt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return AnimatedBuilder(
      animation: widget.viewModel,
      builder: (context, _) {
        final vm = widget.viewModel;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          decoration: BoxDecoration(
            color: p.surfaceLow,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            border: Border.all(color: p.outline),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: p.outlineStrong,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              Row(
                children: [
                  KasirTintedIcon(
                    icon: Icons.payments_outlined,
                    color: p.outflow,
                    size: 19,
                    padding: 7,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'TARIK UANG',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        widget.onCancel ?? () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, size: 15),
                    label: const Text('BATAL'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _SourceMethodButton(
                      label: 'CASH',
                      selected: vm.selectedMethod == PaymentMethod.cash,
                      onTap: () => vm.setMethod(PaymentMethod.cash),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SourceMethodButton(
                      label: 'QRIS',
                      selected: vm.selectedMethod == PaymentMethod.qris,
                      onTap: () => vm.setMethod(PaymentMethod.qris),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'MAKS SALDO ${vm.selectedMethodLabel}: ${CurrencyFormatter.formatIdr(vm.availableBalanceIdr).toUpperCase()}',
                      style: AppTypography.monoStyle(
                        color: p.textMuted,
                        fontSize: 12,
                        useGoogleFonts: useFonts,
                      ),
                    ),
                  ),
                  Text(
                    'SALDO BERKURANG',
                    style: AppTypography.monoStyle(
                      color: p.outflow,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      useGoogleFonts: useFonts,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: vm.exceedsDrawer ? p.outflow : p.outline,
                    width: vm.exceedsDrawer ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _amountController,
                        onChanged: vm.setAmountFromText,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          ThousandsSeparatorInputFormatter(),
                        ],
                        style: AppTypography.monoStyle(
                          color: p.textPrimary,
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          useGoogleFonts: useFonts,
                        ),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          prefixText: 'Rp ',
                          hintText: '0',
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: vm.backspaceDigit,
                      icon: Icon(
                        Icons.backspace_outlined,
                        color: p.textMuted,
                        size: 20,
                      ),
                      tooltip: 'Hapus digit terakhir',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _QuickNominalChip(
                      label: '20.000',
                      selected: vm.amountIdr == 20000,
                      onTap: () => vm.selectPresetAmount(20000),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickNominalChip(
                      label: '50.000',
                      selected: vm.amountIdr == 50000,
                      onTap: () => vm.selectPresetAmount(50000),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickNominalChip(
                      label: '100.000',
                      selected: vm.amountIdr == 100000,
                      onTap: () => vm.selectPresetAmount(100000),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _QuickNominalChip(
                      label: 'SEMUA',
                      selected: vm.availableBalanceIdr > 0 &&
                          vm.amountIdr == vm.availableBalanceIdr,
                      isAccent: true,
                      onTap: vm.selectAllCash,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.outline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdaptiveKvBlock(
                      label: 'Saldo ${vm.selectedMethodLabel} Saat Ini',
                      value: CurrencyFormatter.formatIdr(vm.availableBalanceIdr),
                    ),
                    const SizedBox(height: 10),
                    AdaptiveKvBlock(
                      label: 'Nominal Ditarik',
                      value: '- ${CurrencyFormatter.formatIdr(vm.amountIdr)}',
                      labelColor: p.outflow,
                      valueColor: p.outflow,
                    ),
                    Divider(color: p.outline, height: 22),
                    AdaptiveKvBlock(
                      label: 'SISA ESTIMASI SALDO',
                      value:
                          CurrencyFormatter.formatIdr(vm.estimatedRemainingIdr),
                      valueColor: vm.exceedsDrawer ? p.outflow : p.inflow,
                      valueFontSize: 22,
                    ),
                  ],
                ),
              ),
              if (vm.errorMessage != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.outflowBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: p.outflow.withValues(alpha: 0.35)),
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
              const SizedBox(height: 14),
              SizedBox(
                height: 54,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: vm.isSubmitting ? null : _submit,
                  icon: vm.isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline_rounded, size: 20),
                  label: const Text('KONFIRMASI TARIK UANG'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SourceMethodButton extends StatelessWidget {
  const _SourceMethodButton({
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
      color: selected ? p.primaryAction : p.surfaceHigh,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? Colors.transparent : p.outline,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppTypography.monoStyle(
                color: selected ? p.onPrimaryAction : p.textPrimary,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                useGoogleFonts: useFonts,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickNominalChip extends StatelessWidget {
  const _QuickNominalChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isAccent = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isAccent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    return Material(
      color: selected ? p.primaryAction : p.surfaceHigh,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? p.primaryAction : p.outline,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppTypography.monoStyle(
                color: selected
                    ? p.onPrimaryAction
                    : (isAccent ? p.outflow : p.textPrimary),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                useGoogleFonts: useFonts,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
