import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Allowed purposes for withdrawing physical cash (`Tarik Uang / Kas Keluar`).
enum WithdrawalCategory {
  /// Restocking ingredients or raw materials.
  beliBahan('BELI_BAHAN', 'BELI BAHAN', 'Restock / Bahan Baku'),

  /// Depositing physical cash to a bank account.
  setorBank('SETOR_BANK', 'SETOR BANK', 'Setoran Tunai ke Rekening'),

  /// Miscellaneous store operational expenses.
  operasionalLain(
    'OPERASIONAL_LAIN',
    'OPERASIONAL LAIN',
    'Kebutuhan Harian Toko',
  );

  const WithdrawalCategory(this.apiValue, this.title, this.subtitle);

  /// Backend wire category value.
  final String apiValue;

  /// Uppercase card title shown in the selection list.
  final String title;

  /// Secondary descriptor shown under the category title.
  final String subtitle;
}

/// Verified receipt payload returned after executing a physical cash withdrawal.
class WithdrawalReceipt {
  /// Creates a [WithdrawalReceipt].
  const WithdrawalReceipt({
    required this.transaction,
    required this.previousDrawerCashIdr,
    required this.withdrawnAmountIdr,
    required this.remainingDrawerCashIdr,
  });

  /// Persisted `OUT` transaction row.
  final CashflowTransaction transaction;

  /// Physical cash balance right before withdrawal.
  final int previousDrawerCashIdr;

  /// Withdrawn Rupiah amount.
  final int withdrawnAmountIdr;

  /// Resulting physical cash balance in the drawer.
  final int remainingDrawerCashIdr;
}
