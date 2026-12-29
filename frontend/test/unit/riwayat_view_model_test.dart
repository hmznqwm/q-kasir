import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/view_models/riwayat_view_model.dart';

class _RecordingRiwayatRepo implements LedgerRepository {
  String lastQ = '';
  HistoryRange lastRange = HistoryRange.today;
  String? lastDateFrom;
  String? lastDateTo;
  HistoryCategoryFilter lastCategory = HistoryCategoryFilter.all;
  int fetchCalls = 0;

  @override
  Future<TransactionPage> fetchTransactions({
    String q = '',
    HistoryRange range = HistoryRange.today,
    String? dateFrom,
    String? dateTo,
    HistoryCategoryFilter category = HistoryCategoryFilter.all,
    int limit = 100,
    int offset = 0,
  }) async {
    fetchCalls += 1;
    lastQ = q;
    lastRange = range;
    lastDateFrom = dateFrom;
    lastDateTo = dateTo;
    lastCategory = category;
    return const TransactionPage(
      totalCount: 1,
      groups: <TransactionDayGroup>[
        TransactionDayGroup(
          date: '2026-11-12',
          label: '12 NOV 2026 • REKAP HARI INI',
          netTotalIdr: 85000,
          items: <CashflowTransaction>[
            CashflowTransaction(
              id: 14,
              txCode: 'TX-IN-20261112-0014',
              direction: TransactionDirection.inflow,
              method: PaymentMethod.qris,
              category: 'PENJUALAN',
              title: 'Meja 04',
              amountIdr: 85000,
              note: 'QRIS Statis',
              hasProof: true,
              proofUrl: '/data/local/proofs/qris_demo.png',
              qrisRef: 'NOBU-12345',
              qrisNspn: '93600523001',
              status: 'LUNAS',
              occurredAt: '2026-11-12T14:22:04+07:00',
            ),
          ],
        ),
      ],
      integrity: IntegrityStatus(
        valid: true,
        checkedCount: 15,
        latestHash: '123456abcdef7890',
      ),
    );
  }

  @override
  Future<CashflowTransaction> createTransaction(CreateTransactionInput input) =>
      throw UnimplementedError();

  @override
  Future<WithdrawalReceipt> createWithdrawal({
    required int amountIdr,
    PaymentMethod method = PaymentMethod.cash,
    WithdrawalCategory category = WithdrawalCategory.operasionalLain,
    String note = '',
  }) =>
      throw UnimplementedError();

  @override
  Future<DashboardSummary> fetchDashboard() => throw UnimplementedError();

  @override
  Future<PencatatanSummary> fetchPencatatan() => throw UnimplementedError();

  @override
  Future<ProofUploadResult> uploadProof({
    required String filename,
    required Uint8List bytes,
  }) =>
      throw UnimplementedError();

  @override
  Future<CashflowTransaction> voidTransaction(int txId) =>
      throw UnimplementedError();
}

void main() {
  group('RiwayatViewModel', () {
    test('passes search, custom date range, and category filters accurately',
        () async {
      final repo = _RecordingRiwayatRepo();
      final vm = RiwayatViewModel(
        ledgerRepository: repo,
      );

      await vm.load();
      expect(vm.totalCount, 1);
      expect(vm.integrity?.valid, isTrue);

      await vm.setQuery('8842');
      expect(repo.lastQ, '8842');

      await vm.setCategory(HistoryCategoryFilter.qris);
      expect(repo.lastCategory, HistoryCategoryFilter.qris);

      await vm.setRange(
        HistoryRange.custom,
        pickedRange: DateTimeRange(
          start: DateTime(2026, 11),
          end: DateTime(2026, 11, 12),
        ),
      );
      expect(repo.lastRange, HistoryRange.custom);
      expect(repo.lastDateFrom, '2026-11-01');
      expect(repo.lastDateTo, '2026-11-12');

      final tx = vm.groups.single.items.single;
      expect(
        vm.buildProofImageUrl(tx),
        '/data/local/proofs/qris_demo.png',
      );
    });
  });
}
