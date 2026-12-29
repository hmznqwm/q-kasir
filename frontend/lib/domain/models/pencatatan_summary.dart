import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// 1-tap quick preset product button displayed on Pencatatan Kas.
class QuickPreset {
  /// Creates a [QuickPreset].
  const QuickPreset({
    required this.id,
    required this.label,
    required this.amountIdr,
    required this.defaultMethod,
  });

  /// Database identifier.
  final int id;

  /// Preset item name (e.g. `Paket A (Kopi Susu)`).
  final String label;

  /// Unit price in Rupiah.
  final int amountIdr;

  /// Preferred payment instrument when tapped.
  final PaymentMethod defaultMethod;
}

/// Aggregated state backing the Pencatatan Kas screen.
class PencatatanSummary {
  /// Creates a [PencatatanSummary].
  const PencatatanSummary({
    required this.shiftLabel,
    required this.terminalId,
    required this.todayTxCount,
    required this.cashInTotalIdr,
    required this.cashInCount,
    required this.qrisInTotalIdr,
    required this.qrisInCount,
    required this.drawerCashIdr,
    required this.qrisBalanceIdr,
    required this.presets,
    required this.recentTransactions,
  });

  /// Active cashier shift label.
  final String shiftLabel;

  /// Active POS terminal ID.
  final String terminalId;

  /// Count of inflow transactions recorded today.
  final int todayTxCount;

  /// Today's total incoming physical cash.
  final int cashInTotalIdr;

  /// Today's count of cash inflow transactions.
  final int cashInCount;

  /// Today's total incoming QRIS payments.
  final int qrisInTotalIdr;

  /// Today's count of QRIS inflow transactions.
  final int qrisInCount;

  /// Current available cash inside the drawer.
  final int drawerCashIdr;

  /// Current QRIS wallet balance.
  final int qrisBalanceIdr;

  /// Configured quick presets.
  final List<QuickPreset> presets;

  /// Recent transactions from today (newest first).
  final List<CashflowTransaction> recentTransactions;
}
