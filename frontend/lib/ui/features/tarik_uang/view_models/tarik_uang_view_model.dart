import 'package:flutter/foundation.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';

/// State manager for the `Tarik Uang` modal workflow supporting `CASH` and `QRIS` balances.
class TarikUangViewModel extends ChangeNotifier {
  /// Creates a [TarikUangViewModel].
  TarikUangViewModel({
    required this.ledgerRepository,
    required int initialDrawerCashIdr,
    int initialQrisBalanceIdr = 0,
    PaymentMethod initialMethod = PaymentMethod.cash,
    this.onWithdrawalSuccess,
  })  : _drawerCashIdr = initialDrawerCashIdr,
        _qrisBalanceIdr = initialQrisBalanceIdr,
        _selectedMethod = initialMethod;

  /// Repository executing balance withdrawals in local SQLite.
  final LedgerRepository ledgerRepository;

  /// Callback triggered after a withdrawal persists cleanly.
  final ValueChanged<WithdrawalReceipt>? onWithdrawalSuccess;

  int _drawerCashIdr;
  int _qrisBalanceIdr;
  PaymentMethod _selectedMethod;
  int _amountIdr = 0;
  WithdrawalCategory _selectedCategory = WithdrawalCategory.operasionalLain;
  String _note = '';
  bool _isSubmitting = false;
  String? _errorMessage;

  /// Current available cash balance.
  int get drawerCashIdr => _drawerCashIdr;

  /// Current available QRIS balance.
  int get qrisBalanceIdr => _qrisBalanceIdr;

  /// Active withdrawal source (`CASH` or `QRIS`).
  PaymentMethod get selectedMethod => _selectedMethod;

  /// Short uppercase label for [selectedMethod].
  String get selectedMethodLabel =>
      _selectedMethod == PaymentMethod.qris ? 'QRIS' : 'CASH';

  /// Available balance for the currently chosen [selectedMethod].
  int get availableBalanceIdr =>
      _selectedMethod == PaymentMethod.cash ? _drawerCashIdr : _qrisBalanceIdr;

  /// Configured withdrawal nominal in Rupiah.
  int get amountIdr => _amountIdr;

  /// Chosen withdrawal expense category.
  WithdrawalCategory get selectedCategory => _selectedCategory;

  /// Optional contextual note for ledger audit.
  String get note => _note;

  /// True while the withdrawal request is in flight.
  bool get isSubmitting => _isSubmitting;

  /// Latest validation or persistence error message, if any.
  String? get errorMessage => _errorMessage;

  /// Remaining balance for the active source after the configured withdrawal amount.
  int get estimatedRemainingIdr => availableBalanceIdr - _amountIdr;

  /// Whether [amountIdr] is positive and does not exceed [availableBalanceIdr].
  bool get isValidAmount => _amountIdr > 0 && _amountIdr <= availableBalanceIdr;

  /// True when [amountIdr] exceeds current available balance.
  bool get exceedsDrawer => _amountIdr > availableBalanceIdr;

  /// Switches withdrawal source between `CASH` and `QRIS`.
  void setMethod(PaymentMethod method) {
    _selectedMethod = method;
    _errorMessage = null;
    notifyListeners();
  }

  /// Updates withdrawal nominal from digit string input.
  void setAmountFromText(String rawDigits) {
    final clean = rawDigits.replaceAll(RegExp(r'[^0-9]'), '');
    final parsed = clean.isEmpty ? 0 : (int.tryParse(clean) ?? _amountIdr);
    _amountIdr = parsed;
    _errorMessage = null;
    notifyListeners();
  }

  /// Sets nominal directly from a quick chip preset.
  void selectPresetAmount(int valueIdr) {
    _amountIdr = valueIdr;
    _errorMessage = null;
    notifyListeners();
  }

  /// Sets nominal to the entire available balance for [selectedMethod].
  void selectAllCash() {
    _amountIdr = availableBalanceIdr;
    _errorMessage = null;
    notifyListeners();
  }

  /// Removes the rightmost digit from [amountIdr].
  void backspaceDigit() {
    _amountIdr = _amountIdr ~/ 10;
    _errorMessage = null;
    notifyListeners();
  }

  /// Selects a [WithdrawalCategory].
  void setCategory(WithdrawalCategory category) {
    _selectedCategory = category;
    _errorMessage = null;
    notifyListeners();
  }

  /// Updates optional detail note.
  void setNote(String value) {
    _note = value;
  }

  /// Submits the withdrawal to local SQLite storage.
  Future<WithdrawalReceipt?> submit() async {
    if (_isSubmitting) {
      return null;
    }
    if (_amountIdr <= 0) {
      _errorMessage = 'Nominal penarikan harus lebih dari Rp 0.';
      notifyListeners();
      return null;
    }
    if (_amountIdr > availableBalanceIdr) {
      _errorMessage = 'Nominal melebihi sisa saldo $selectedMethodLabel.';
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final receipt = await ledgerRepository.createWithdrawal(
        amountIdr: _amountIdr,
        method: _selectedMethod,
        category: _selectedCategory,
        note: _note.trim(),
      );
      if (_selectedMethod == PaymentMethod.qris) {
        _qrisBalanceIdr = receipt.remainingDrawerCashIdr;
      } else {
        _drawerCashIdr = receipt.remainingDrawerCashIdr;
      }
      onWithdrawalSuccess?.call(receipt);
      return receipt;
    } on LedgerException catch (error) {
      _errorMessage = error.message;
      return null;
    } on Exception {
      _errorMessage = 'Gagal memproses penarikan saldo.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
