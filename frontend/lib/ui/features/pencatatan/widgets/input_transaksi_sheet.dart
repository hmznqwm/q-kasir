import 'package:flutter/material.dart';
import 'package:quick_cashflow_ledger/core/theme/app_colors.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/theme/app_typography.dart';
import 'package:quick_cashflow_ledger/core/utils/currency_formatter.dart';
import 'package:quick_cashflow_ledger/core/utils/thousands_separator_input_formatter.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/view_models/pencatatan_view_model.dart';

/// Submit callback signature for [InputTransaksiSheet].
typedef SubmitManualTransactionCallback = Future<bool> Function({
  required TransactionDirection direction,
  required PaymentMethod method,
  required int amountIdr,
  required String title,
  required String note,
  required bool attachProof,
  PickedProofFile? proofFile,
});

/// Modal form for manual inflow/outflow transactions with Wrap quick chips & QRIS proof upload.
class InputTransaksiSheet extends StatefulWidget {
  /// Creates an [InputTransaksiSheet].
  const InputTransaksiSheet({
    super.key,
    required this.drawerCashIdr,
    required this.qrisBalanceIdr,
    required this.onPickProof,
    this.onCaptureProof,
    required this.onSubmit,
    this.onClose,
  });

  /// Available physical cash balance in the drawer.
  final int drawerCashIdr;

  /// Available QRIS balance.
  final int qrisBalanceIdr;

  /// Opens gallery/file picker returning an auto-compressed proof photo.
  final Future<PickedProofFile?> Function() onPickProof;

  /// Optional camera capture callback returning an auto-compressed proof photo.
  final Future<PickedProofFile?> Function()? onCaptureProof;

  /// Callback persisting the submitted form; returns true on success.
  final SubmitManualTransactionCallback onSubmit;

  /// Optional close button callback (defaults to `Navigator.maybePop`).
  final VoidCallback? onClose;

  @override
  State<InputTransaksiSheet> createState() => _InputTransaksiSheetState();
}

class _InputTransaksiSheetState extends State<InputTransaksiSheet> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  TransactionDirection _direction = TransactionDirection.inflow;
  PaymentMethod _method = PaymentMethod.cash;
  bool _attachProof = false;
  PickedProofFile? _proofFile;
  bool _isBusy = false;
  bool _isPickingProof = false;
  String? _validationError;

  static const List<int> _quickSteps = <int>[
    10000,
    20000,
    50000,
    100000,
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  int get _maxAvailableBalance =>
      _method == PaymentMethod.cash ? widget.drawerCashIdr : widget.qrisBalanceIdr;

  String get _maxBalanceLabel => _method == PaymentMethod.cash
      ? 'MAKS SALDO CASH: ${CurrencyFormatter.formatIdr(widget.drawerCashIdr)}'
      : 'MAKS SALDO QRIS: ${CurrencyFormatter.formatIdr(widget.qrisBalanceIdr)}';

  void _selectDirection(TransactionDirection next) {
    setState(() {
      _direction = next;
      _validationError = null;
      if (_proofFile != null) {
        _attachProof = true;
      } else if (next == TransactionDirection.inflow &&
          _method == PaymentMethod.qris) {
        _attachProof = true;
      } else if (next == TransactionDirection.outflow) {
        _attachProof = false;
      }
    });
  }

  void _selectMethod(PaymentMethod next) {
    setState(() {
      _method = next;
      _validationError = null;
      if (_proofFile != null) {
        _attachProof = true;
      } else if (_direction == TransactionDirection.inflow &&
          next == PaymentMethod.qris) {
        _attachProof = true;
      } else if (next == PaymentMethod.cash &&
          _direction == TransactionDirection.outflow) {
        _attachProof = false;
      }
    });
  }

  void _addNominal(int delta) {
    final current = CurrencyFormatter.parseDigits(_amountController.text);
    final updated = current + delta;
    final formatted =
        updated <= 0 ? '' : CurrencyFormatter.formatThousands(updated);
    setState(() {
      _amountController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
      _validationError = null;
    });
  }

  Future<void> _pickProofWith(Future<PickedProofFile?> Function() picker) async {
    if (_isBusy || _isPickingProof) {
      return;
    }
    setState(() {
      _isPickingProof = true;
      _validationError = null;
    });
    try {
      final picked = await picker();
      if (!mounted || picked == null) {
        return;
      }
      setState(() {
        _proofFile = picked;
        _attachProof = true;
        _validationError = null;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isPickingProof = false;
        });
      }
    }
  }

  Future<void> _handlePickProof() => _pickProofWith(widget.onPickProof);

  Future<void> _handleCaptureProof() =>
      _pickProofWith(widget.onCaptureProof ?? widget.onPickProof);

  Future<void> _handleSubmit() async {
    final amountIdr = CurrencyFormatter.parseDigits(_amountController.text);
    if (amountIdr <= 0) {
      setState(() {
        _validationError = 'Nominal transaksi harus lebih dari Rp 0.';
      });
      return;
    }

    if (_direction == TransactionDirection.outflow &&
        amountIdr > _maxAvailableBalance) {
      setState(() {
        _validationError =
            'Nominal melebihi batas saldo: ${CurrencyFormatter.formatIdr(_maxAvailableBalance)}.';
      });
      return;
    }

    if (_attachProof && _proofFile == null) {
      setState(() {
        _validationError =
            'Mohon pilih foto bukti transfer QRIS terlebih dahulu.';
      });
      return;
    }

    final rawTitle = _titleController.text.trim();
    final effectiveTitle = rawTitle.isNotEmpty
        ? rawTitle
        : (_direction == TransactionDirection.inflow
            ? (_method == PaymentMethod.qris
                ? 'Penjualan QRIS'
                : 'Penjualan Tunai')
            : 'Pengeluaran Operasional');

    setState(() {
      _isBusy = true;
      _validationError = null;
    });

    final ok = await widget.onSubmit(
      direction: _direction,
      method: _method,
      amountIdr: amountIdr,
      title: effectiveTitle,
      note: rawTitle.isEmpty ? 'Input manual kasir' : rawTitle,
      attachProof: _attachProof,
      proofFile: _proofFile,
    );

    if (!mounted) {
      return;
    }
    setState(() {
      _isBusy = false;
      if (!ok) {
        _validationError ??= 'Gagal menyimpan transaksi ke database lokal.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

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
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: p.primaryAction.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.edit_note_rounded,
                  size: 20,
                  color: p.primaryAction,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'INPUT TRANSAKSI',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.close_rounded, color: p.textMuted),
                tooltip: 'Tutup',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SegmentButton(
                  label: 'PEMASUKAN',
                  selected: _direction == TransactionDirection.inflow,
                  onTap: () => _selectDirection(TransactionDirection.inflow),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SegmentButton(
                  label: 'PENGELUARAN',
                  selected: _direction == TransactionDirection.outflow,
                  isDestructive: true,
                  onTap: () => _selectDirection(TransactionDirection.outflow),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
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
                  'NOMINAL TRANSAKSI',
                  style: AppTypography.monoStyle(
                    color: p.textMuted,
                    fontSize: 12,
                    useGoogleFonts: useFonts,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _direction == TransactionDirection.outflow
                      ? _maxBalanceLabel
                      : 'NOMINAL PAS',
                  style: AppTypography.monoStyle(
                    color: _direction == TransactionDirection.outflow
                        ? p.outflow
                        : p.inflow,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    useGoogleFonts: useFonts,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _amountController,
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
                    prefixText: 'Rp ',
                    hintText: '0',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < _quickSteps.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Material(
                    color: p.surfaceHigh,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _addNominal(_quickSteps[i]),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 10,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.outline),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '+${CurrencyFormatter.formatIdr(_quickSteps[i]).replaceFirst("Rp ", "")}',
                            maxLines: 1,
                            softWrap: false,
                            style: AppTypography.monoStyle(
                              color: p.textPrimary,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              useGoogleFonts: useFonts,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'METODE PEMBAYARAN',
            style: AppTypography.monoStyle(
              color: p.textMuted,
              fontSize: 12,
              useGoogleFonts: useFonts,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SegmentButton(
                  label: 'CASH',
                  selected: _method == PaymentMethod.cash,
                  onTap: () => _selectMethod(PaymentMethod.cash),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SegmentButton(
                  label: 'QRIS',
                  selected: _method == PaymentMethod.qris,
                  onTap: () => _selectMethod(PaymentMethod.qris),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              setState(() {
                _attachProof = !_attachProof;
                _validationError = null;
              });
            },
            child: Row(
              children: [
                Checkbox(
                  value: _attachProof,
                  onChanged: (checked) {
                    setState(() {
                      _attachProof = checked ?? false;
                      _validationError = null;
                    });
                  },
                ),
                Expanded(
                  child: Text(
                    'SERTAKAN BUKTI TRANSFER',
                    style: AppTypography.monoStyle(
                      color: p.textPrimary,
                      fontSize: 13,
                      useGoogleFonts: useFonts,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_attachProof) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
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
                    'FOTO BUKTI PEMBAYARAN',
                    style: AppTypography.monoStyle(
                      color: p.textMuted,
                      fontSize: 11,
                      letterSpacing: 0.5,
                      useGoogleFonts: useFonts,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _proofFile != null ? 'TERLAMPIR' : 'BELUM DIPILIH',
                    style: AppTypography.monoStyle(
                      color: _proofFile != null ? p.inflow : p.outflow,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      useGoogleFonts: useFonts,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_proofFile != null) ...[
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 48,
                            height: 48,
                            color: p.surfaceHigh,
                            child: Image.memory(
                              _proofFile!.bytes,
                              width: 48,
                              height: 48,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.photo_camera_outlined,
                                size: 20,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _proofFile!.filename,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.monoStyle(
                                  color: p.textPrimary,
                                  fontSize: 12,
                                  useGoogleFonts: useFonts,
                                ),
                              ),
                              Text(
                                'Siap disimpan • ${(_proofFile!.bytes.length / 1024).toStringAsFixed(1)} KB',
                                style: TextStyle(
                                  color: p.inflow,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed: (_isBusy || _isPickingProof)
                              ? null
                              : _handlePickProof,
                          child: const Text('UBAH'),
                        ),
                        TextButton(
                          onPressed: (_isBusy || _isPickingProof)
                              ? null
                              : () {
                                  setState(() {
                                    _proofFile = null;
                                  });
                                },
                          child: Text(
                            'HAPUS',
                            style: TextStyle(color: p.outflow),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Text(
                      'Foto otomatis dikompres kecil dan disimpan lokal di perangkat.',
                      style: TextStyle(color: p.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: (_isBusy || _isPickingProof)
                                ? null
                                : _handlePickProof,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.photo_library_outlined, size: 17),
                                  SizedBox(width: 6),
                                  Text('PILIH FOTO'),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: (_isBusy || _isPickingProof)
                                ? null
                                : _handleCaptureProof,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 10,
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.photo_camera_outlined, size: 17),
                                  SizedBox(width: 6),
                                  Text('KAMERA'),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Pelanggan / Keterangan Item',
              hintText: 'Contoh: Pelanggan Meja 04',
              prefixIcon: Icon(Icons.receipt_outlined, size: 18),
            ),
          ),
          if (_validationError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.outflowBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.outflow.withValues(alpha: 0.35)),
              ),
              child: Text(
                _validationError!,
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
            height: 52,
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isBusy ? null : _handleSubmit,
              icon: _isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline_rounded, size: 20),
              label: const Text('SIMPAN TRANSAKSI'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.isDestructive = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final useFonts = context.useGoogleFonts;

    final bg = selected
        ? (isDestructive ? p.outflowOnContainer : p.primaryAction)
        : p.surfaceHigh;
    final fg = selected
        ? (isDestructive ? Colors.white : p.onPrimaryAction)
        : p.textPrimary;

    return Material(
      color: bg,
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
                color: fg,
                fontSize: 13,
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
