import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/view_models/dashboard_view_model.dart';

class _FakeSettingsRepository implements SettingsRepository {
  int targetIdr = 500000;

  @override
  Future<LedgerSettings> fetchSettings() async => LedgerSettings(
        merchantName: 'Quick Cashflow POS',
        shiftLabel: 'SHIFT PAGI • KASIR 01',
        terminalId: '#ID-JKT-098',
        targetKasKecilIdr: targetIdr,
        updatedAt: '2026-11-12T10:00:00+07:00',
      );

  @override
  Future<LedgerSettings> updateTargetKasKecil(int newTargetIdr) async {
    targetIdr = newTargetIdr;
    return fetchSettings();
  }

  @override
  Future<LedgerSettings> updateShift({
    String? shiftLabel,
    String? terminalId,
  }) =>
      fetchSettings();
}

class _FakeLedgerRepository implements LedgerRepository {
  DashboardSummary? nextDashboard;
  Exception? nextError;
  int loadCalls = 0;

  @override
  Future<DashboardSummary> fetchDashboard() async {
    loadCalls += 1;
    if (nextError != null) {
      throw nextError!;
    }
    return nextDashboard!;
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
  Future<PencatatanSummary> fetchPencatatan() => throw UnimplementedError();

  @override
  Future<TransactionPage> fetchTransactions({
    String q = '',
    HistoryRange range = HistoryRange.today,
    String? dateFrom,
    String? dateTo,
    HistoryCategoryFilter category = HistoryCategoryFilter.all,
    int limit = 100,
    int offset = 0,
  }) =>
      throw UnimplementedError();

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

DashboardSummary _sampleDashboard({
  int targetIdr = 500000,
  int drawerCashIdr = 450000,
}) {
  return DashboardSummary(
    merchantName: 'Quick Cashflow POS',
    shiftLabel: 'SHIFT PAGI • KASIR 01',
    terminalId: '#ID-JKT-098',
    currentDateLabel: 'KAMIS, 12 NOVEMBER 2026',
    drawerCashIdr: drawerCashIdr,
    targetKasKecilIdr: targetIdr,
    drawerDeltaIdr: drawerCashIdr - targetIdr,
    qrisBalanceIdr: 320000,
    weeklyGrossRevenueIdr: 1850000,
    todayTxCount: 38,
    todayAverageIdr: 20250,
    todayGrossInIdr: 769500,
    trend7Days: const <DailyRevenuePoint>[
      DailyRevenuePoint(
        date: '2026-11-12',
        dayLabel: 'KAM',
        totalInIdr: 395000,
        isToday: true,
      ),
    ],
    integrity: const IntegrityStatus(
      valid: true,
      checkedCount: 15,
      latestHash: 'abc123def456',
    ),
  );
}

void main() {
  group('DashboardViewModel', () {
    test('loads dashboard summary and handles LedgerException cleanly', () async {
      final settingsRepo = _FakeSettingsRepository();
      final ledgerRepo = _FakeLedgerRepository()
        ..nextDashboard = _sampleDashboard();

      final vm = DashboardViewModel(
        ledgerRepository: ledgerRepo,
        settingsRepository: settingsRepo,
      );

      await vm.load();
      expect(vm.summary, isNotNull);
      expect(vm.summary!.drawerCashIdr, 450000);
      expect(vm.errorMessage, isNull);
      expect(vm.isLoading, isFalse);

      ledgerRepo.nextError = const LedgerException('Database lokal terkunci');
      await vm.load();
      expect(vm.errorMessage, contains('Database lokal terkunci'));
      expect(vm.isLoading, isFalse);
    });

    test('updates target kas kecil and refreshes summary', () async {
      final settingsRepo = _FakeSettingsRepository();
      final ledgerRepo = _FakeLedgerRepository()
        ..nextDashboard = _sampleDashboard();

      final vm = DashboardViewModel(
        ledgerRepository: ledgerRepo,
        settingsRepository: settingsRepo,
      );
      await vm.load();

      ledgerRepo.nextDashboard = _sampleDashboard(targetIdr: 750000);
      final ok = await vm.updateTargetKasKecil(750000);

      expect(ok, isTrue);
      expect(settingsRepo.targetIdr, 750000);
      expect(vm.summary!.targetKasKecilIdr, 750000);
      expect(vm.summary!.drawerDeltaIdr, -300000);
      expect(ledgerRepo.loadCalls, 2);
    });
  });
}
