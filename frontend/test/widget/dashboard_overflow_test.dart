import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/view_models/dashboard_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/dashboard/views/dashboard_screen.dart';

class _FakeSettingsRepository implements SettingsRepository {
  @override
  Future<LedgerSettings> fetchSettings() async => const LedgerSettings(
        merchantName: 'Quick Cashflow POS',
        shiftLabel: 'SHIFT PAGI • KASIR 01',
        terminalId: '#ID-JKT-098',
        targetKasKecilIdr: 500000,
        updatedAt: '2026-11-12T10:00:00+07:00',
      );

  @override
  Future<LedgerSettings> updateTargetKasKecil(int targetIdr) => fetchSettings();

  @override
  Future<LedgerSettings> updateShift({
    String? shiftLabel,
    String? terminalId,
  }) =>
      fetchSettings();
}

class _ExtremeDashboardRepo implements LedgerRepository {
  @override
  Future<DashboardSummary> fetchDashboard() async {
    return const DashboardSummary(
      merchantName: 'Quick Cashflow POS',
      shiftLabel: 'SHIFT PAGI • KASIR 01',
      terminalId: '#ID-JKT-098',
      currentDateLabel: 'KAMIS, 12 NOVEMBER 2026',
      drawerCashIdr: 999999999999,
      targetKasKecilIdr: 125000000000,
      drawerDeltaIdr: 874999999999,
      qrisBalanceIdr: 999999999999,
      weeklyGrossRevenueIdr: 999999999999,
      todayTxCount: 1420,
      todayAverageIdr: 88500000,
      todayGrossInIdr: 999999999999,
      trend7Days: <DailyRevenuePoint>[
        DailyRevenuePoint(
          date: '2026-11-06',
          dayLabel: 'JUM',
          totalInIdr: 120000000000,
          isToday: false,
        ),
        DailyRevenuePoint(
          date: '2026-11-07',
          dayLabel: 'SAB',
          totalInIdr: 145000000000,
          isToday: false,
        ),
        DailyRevenuePoint(
          date: '2026-11-08',
          dayLabel: 'MIN',
          totalInIdr: 110000000000,
          isToday: false,
        ),
        DailyRevenuePoint(
          date: '2026-11-09',
          dayLabel: 'SEN',
          totalInIdr: 185000000000,
          isToday: false,
        ),
        DailyRevenuePoint(
          date: '2026-11-10',
          dayLabel: 'SEL',
          totalInIdr: 160000000000,
          isToday: false,
        ),
        DailyRevenuePoint(
          date: '2026-11-11',
          dayLabel: 'RAB',
          totalInIdr: 220000000000,
          isToday: false,
        ),
        DailyRevenuePoint(
          date: '2026-11-12',
          dayLabel: 'KAM',
          totalInIdr: 999999999999,
          isToday: true,
        ),
      ],
      integrity: IntegrityStatus(
        valid: true,
        checkedCount: 99,
        latestHash: 'abcdef123456',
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

void main() {
  Future<DashboardViewModel> buildVm() async {
    final vm = DashboardViewModel(
      ledgerRepository: _ExtremeDashboardRepo(),
      settingsRepository: _FakeSettingsRepository(),
    );
    await vm.load();
    return vm;
  }

  for (final isDark in <bool>[false, true]) {
    for (final viewport in const <Size>[
      Size(320, 640),
      Size(390, 844),
      Size(1024, 768),
    ]) {
      testWidgets(
        'Dashboard renders 12-digit Rupiah stacked vertically with zero overflow (${isDark ? "Dark" : "Light"}, ${viewport.width.toInt()}px)',
        (tester) async {
          await tester.binding.setSurfaceSize(viewport);
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final vm = await buildVm();
          var tarikTapped = false;

          await tester.pumpWidget(
            MaterialApp(
              theme: isDark ? AppTheme.dark() : AppTheme.light(),
              home: Scaffold(
                body: DashboardScreen(
                  viewModel: vm,
                  onTapTarikUang: () => tarikTapped = true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('SISA KAS FISIK (LACI)'), findsOneWidget);
          expect(find.text('Rp 999.999.999.999'), findsWidgets);

          expect(find.textContaining('TARGET KAS KECIL'), findsNothing);
          expect(find.text('SETTLEMENT H-0'), findsNothing);
          expect(find.text('KUMULATIF MINGGUAN'), findsNothing);

          final qrisTitlePos =
              tester.getTopLeft(find.text('SALDO QRIS (BANK)'));
          final omzetTitlePos =
              tester.getTopLeft(find.text('TOTAL OMZET AWAL'));
          expect(omzetTitlePos.dy, greaterThan(qrisTitlePos.dy));

          final txCountPos =
              tester.getTopLeft(find.text('1420 TRANSAKSI HARI INI'));
          final avgPos = tester.getTopLeft(find.textContaining('RATA-RATA:'));
          expect(avgPos.dy, greaterThan(txCountPos.dy));

          final chartTitlePos =
              tester.getTopLeft(find.text('TREN OMZET 7 HARI'));
          final chartTotalPos =
              tester.getTopLeft(find.text('Rp 1000B TOTAL'));
          expect(chartTotalPos.dy, greaterThan(chartTitlePos.dy));

          expect(find.textContaining('SHIFT PAGI'), findsNothing);
          expect(find.textContaining('DASHBOARD /'), findsNothing);

          final tarikButton = find.text('TARIK UANG');
          await tester.ensureVisible(tarikButton);
          await tester.tap(tarikButton);
          expect(tarikTapped, isTrue);
        },
      );
    }
  }
}
