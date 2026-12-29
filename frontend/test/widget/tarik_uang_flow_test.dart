import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/app.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/data/services/theme_storage_service.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/core/theme_controller.dart';
import 'package:quick_cashflow_ledger/ui/features/tarik_uang/widgets/sukses_tarik_uang_dialog.dart';
import 'package:quick_cashflow_ledger/ui/features/tarik_uang/widgets/tarik_uang_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class _EndToEndFakeRepo implements LedgerRepository {
  int drawerCashIdr = 450000;
  int qrisBalanceIdr = 320000;
  int outCount = 0;

  @override
  Future<DashboardSummary> fetchDashboard() async {
    return DashboardSummary(
      merchantName: 'Quick Cashflow POS',
      shiftLabel: 'SHIFT PAGI • KASIR 01',
      terminalId: '#ID-JKT-098',
      currentDateLabel: 'KAMIS, 12 NOVEMBER 2026',
      drawerCashIdr: drawerCashIdr,
      targetKasKecilIdr: 500000,
      drawerDeltaIdr: drawerCashIdr - 500000,
      qrisBalanceIdr: qrisBalanceIdr,
      weeklyGrossRevenueIdr: 1850000,
      todayTxCount: 5,
      todayAverageIdr: 150000,
      todayGrossInIdr: 750000,
      trend7Days: const <DailyRevenuePoint>[
        DailyRevenuePoint(
          date: '2026-11-12',
          dayLabel: 'KAM',
          totalInIdr: 750000,
          isToday: true,
        ),
      ],
      integrity: const IntegrityStatus(
        valid: true,
        checkedCount: 5,
        latestHash: 'hash123456',
      ),
    );
  }

  @override
  Future<PencatatanSummary> fetchPencatatan() async {
    return PencatatanSummary(
      shiftLabel: 'SHIFT PAGI • KASIR 01',
      terminalId: '#ID-JKT-098',
      todayTxCount: 5,
      cashInTotalIdr: 450000,
      cashInCount: 3,
      qrisInTotalIdr: 300000,
      qrisInCount: 2,
      drawerCashIdr: drawerCashIdr,
      qrisBalanceIdr: qrisBalanceIdr,
      presets: const <QuickPreset>[
        QuickPreset(
          id: 1,
          label: 'Paket A (Kopi Susu)',
          amountIdr: 10000,
          defaultMethod: PaymentMethod.cash,
        ),
      ],
      recentTransactions: const <CashflowTransaction>[],
    );
  }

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
    return TransactionPage(
      totalCount: outCount,
      groups: <TransactionDayGroup>[
        if (outCount > 0)
          const TransactionDayGroup(
            date: '2026-11-12',
            label: '12 NOV 2026 • REKAP HARI INI',
            netTotalIdr: -100000,
            items: <CashflowTransaction>[
              CashflowTransaction(
                id: 88,
                txCode: 'TX-OUT-20261112-8843',
                direction: TransactionDirection.outflow,
                method: PaymentMethod.cash,
                category: 'BELI_BAHAN',
                title: 'Beli es batu & cup plastik',
                amountIdr: 100000,
                note: 'Beli es batu & cup plastik',
                status: 'BELI BAHAN',
                occurredAt: '2026-11-12T14:35:10+07:00',
              ),
            ],
          ),
      ],
      integrity: const IntegrityStatus(
        valid: true,
        checkedCount: 6,
        latestHash: 'hash999999',
      ),
    );
  }

  @override
  Future<WithdrawalReceipt> createWithdrawal({
    required int amountIdr,
    PaymentMethod method = PaymentMethod.cash,
    WithdrawalCategory category = WithdrawalCategory.operasionalLain,
    String note = '',
  }) async {
    final prev = method == PaymentMethod.qris ? qrisBalanceIdr : drawerCashIdr;
    if (method == PaymentMethod.qris) {
      qrisBalanceIdr -= amountIdr;
    } else {
      drawerCashIdr -= amountIdr;
    }
    final remaining =
        method == PaymentMethod.qris ? qrisBalanceIdr : drawerCashIdr;
    outCount += 1;
    return WithdrawalReceipt(
      transaction: CashflowTransaction(
        id: 88,
        txCode: 'TX-OUT-20261112-8843',
        direction: TransactionDirection.outflow,
        method: method,
        category: category.apiValue,
        title: category.title,
        amountIdr: amountIdr,
        note: note,
        status: category.title,
        occurredAt: '2026-11-12T14:35:10+07:00',
      ),
      previousDrawerCashIdr: prev,
      withdrawnAmountIdr: amountIdr,
      remainingDrawerCashIdr: remaining,
    );
  }

  @override
  Future<CashflowTransaction> createTransaction(CreateTransactionInput input) =>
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
  testWidgets(
    'Full ShellScaffold + Tarik Uang + Sukses + STRUK + Light/Dark toggle flow passes cleanly at 390px and 320px',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final storage = ThemeStorageService(prefs);
      final themeController = ThemeController(storage);
      await themeController.load();

      final ledgerRepo = _EndToEndFakeRepo();
      final settingsRepo = _FakeSettingsRepository();

      await tester.pumpWidget(
        QuickCashflowApp(
          themeController: themeController,
          ledgerRepository: ledgerRepo,
          settingsRepository: settingsRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Rp 450.000'), findsOneWidget);

      // Toggle Light -> Dark via AppBar icon
      await tester.tap(find.byIcon(Icons.dark_mode_rounded));
      await tester.pumpAndSettle();
      expect(themeController.isDark, isTrue);

      // Open Tarik Uang sheet
      final tarikCta = find.text('TARIK UANG');
      await tester.ensureVisible(tarikCta);
      await tester.tap(tarikCta);
      await tester.pumpAndSettle();

      // Verify clean UI without (KAS KELUAR), KEPERLUAN PENARIKAN, CATATAN DETAIL, or (LACI)
      expect(find.text('TARIK UANG (KAS KELUAR)'), findsNothing);
      expect(find.text('KEPERLUAN PENARIKAN'), findsNothing);
      expect(find.text('CATATAN DETAIL (OPSIONAL)'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(TarikUangSheet),
          matching: find.textContaining('(LACI)'),
        ),
        findsNothing,
      );

      // Verify CASH & QRIS selector buttons above balance input
      final cashBtnY = tester.getCenter(find.text('CASH')).dy;
      expect(tester.getCenter(find.text('QRIS')).dy, closeTo(cashBtnY, 1.0));
      expect(find.textContaining('MAKS SALDO CASH:'), findsOneWidget);

      // Verify QRIS balance toggle works cleanly, then switch back to CASH
      await tester.tap(find.text('QRIS'));
      await tester.pumpAndSettle();
      expect(find.textContaining('MAKS SALDO QRIS: RP 320.000'), findsOneWidget);
      await tester.tap(find.text('CASH'));
      await tester.pumpAndSettle();

      // Verify 4 smart nominal chips share one single horizontal row
      final chip20 = tester.getCenter(find.text('20.000')).dy;
      expect(tester.getCenter(find.text('50.000')).dy, closeTo(chip20, 1.0));
      expect(tester.getCenter(find.text('100.000')).dy, closeTo(chip20, 1.0));
      expect(tester.getCenter(find.text('SEMUA')).dy, closeTo(chip20, 1.0));

      // Verify raw digit entry formats with thousand dots and chips keep dots synced
      await tester.enterText(find.byType(TextField).first, '250000');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '250.000',
      );

      await tester.tap(find.text('100.000'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '100.000',
      );

      // Verify stacked Impact Breakdown labels sit above values
      final labelPos = tester.getTopLeft(find.text('SISA ESTIMASI SALDO'));
      final valPos = tester.getTopLeft(find.text('Rp 350.000'));
      expect(valPos.dy, greaterThan(labelPos.dy));

      final confirmBtn = find.text('KONFIRMASI TARIK UANG');
      await tester.ensureVisible(confirmBtn);
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();

      // Sukses Tarik Uang Dialog (plus live-refreshed Dashboard behind it!)
      expect(find.text('PENARIKAN SALDO SUKSES'), findsOneWidget);
      expect(find.text('- Rp 100.000'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(SuksesTarikUangDialog),
          matching: find.text('Rp 350.000'),
        ),
        findsOneWidget,
      );
      expect(find.text('Rp 350.000'), findsNWidgets(2));

      // Resize cleanly to narrow 320x640 while Sukses dialog & Shell are active
      await tester.binding.setSurfaceSize(const Size(320, 640));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Open STRUK preview modal
      final strukBtn = find.text('STRUK');
      await tester.ensureVisible(strukBtn);
      await tester.tap(strukBtn);
      await tester.pumpAndSettle();
      expect(find.text('STRUK TARIK UANG'), findsOneWidget);
      expect(find.text('SALIN STRUK'), findsOneWidget);
      await tester.tap(find.text('TUTUP'));
      await tester.pumpAndSettle();

      // Navigate via RIWAYAT button on Sukses dialog
      final riwayatBtn = find.descendant(
        of: find.byType(SuksesTarikUangDialog),
        matching: find.text('RIWAYAT'),
      );
      await tester.ensureVisible(riwayatBtn);
      await tester.tap(riwayatBtn);
      await tester.pumpAndSettle();

      expect(find.text('RIWAYAT TRANSAKSI'), findsOneWidget);
      expect(find.text('TX-OUT-20261112-8843'), findsNothing);
      expect(find.textContaining('TX-OUT-20261112-8843'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
