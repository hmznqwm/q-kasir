import 'dart:typed_data';

import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';

/// Repository interface for reading and mutating local offline ledger state.
abstract interface class LedgerRepository {
  /// Fetches Dashboard summary, 7-day trend, and integrity verification.
  Future<DashboardSummary> fetchDashboard();

  /// Fetches Pencatatan shift summary, presets, and recent transactions.
  Future<PencatatanSummary> fetchPencatatan();

  /// Queries filtered, day-grouped ledger entries for Riwayat Kas.
  Future<TransactionPage> fetchTransactions({
    String q = '',
    HistoryRange range = HistoryRange.today,
    String? dateFrom,
    String? dateTo,
    HistoryCategoryFilter category = HistoryCategoryFilter.all,
    int limit = 100,
    int offset = 0,
  });

  /// Saves a QRIS proof image in local device storage and returns file metadata.
  Future<ProofUploadResult> uploadProof({
    required String filename,
    required Uint8List bytes,
  });

  /// Creates a manual or preset inflow/outflow transaction.
  Future<CashflowTransaction> createTransaction(CreateTransactionInput input);

  /// Records a compensating `KOREKSI` void entry against [txId].
  Future<CashflowTransaction> voidTransaction(int txId);

  /// Withdraws funds from the chosen balance (`CASH` or `QRIS`).
  Future<WithdrawalReceipt> createWithdrawal({
    required int amountIdr,
    PaymentMethod method = PaymentMethod.cash,
    WithdrawalCategory category = WithdrawalCategory.operasionalLain,
    String note = '',
  });
}
