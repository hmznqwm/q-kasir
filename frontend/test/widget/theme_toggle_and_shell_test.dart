import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/app.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/core/widgets/adaptive_kv_block.dart';
import 'package:quick_cashflow_ledger/core/widgets/ledger_app_bar.dart';
import 'package:quick_cashflow_ledger/core/widgets/ledger_bottom_nav.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/data/services/theme_storage_service.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/core/theme_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ShellFakeLedgerRepo implements LedgerRepository {
  @override
  Future<DashboardSummary> fetchDashboard() async => const DashboardSummary(
        merchantName: 'Quick Cashflow POS',
        shiftLabel: 'SHIFT PAGI • KASIR 01',
        terminalId: '#ID-JKT-098',
        currentDateLabel: 'KAMIS, 12 NOVEMBER 2026',
        drawerCashIdr: 0,
        targetKasKecilIdr: 500000,
        drawerDeltaIdr: -500000,
        qrisBalanceIdr: 0,
        weeklyGrossRevenueIdr: 0,
        todayTxCount: 0,
        todayAverageIdr: 0,
        todayGrossInIdr: 0,
        trend7Days: <DailyRevenuePoint>[],
        integrity: IntegrityStatus(valid: true, checkedCount: 0, latestHash: ''),
      );

  @override
  Future<PencatatanSummary> fetchPencatatan() async => const PencatatanSummary(
        shiftLabel: 'SHIFT PAGI • KASIR 01',
        terminalId: '#ID-JKT-098',
        todayTxCount: 0,
        cashInTotalIdr: 0,
        cashInCount: 0,
        qrisInTotalIdr: 0,
        qrisInCount: 0,
        drawerCashIdr: 0,
        qrisBalanceIdr: 0,
        presets: <QuickPreset>[],
        recentTransactions: <CashflowTransaction>[],
      );

  @override
  Future<TransactionPage> fetchTransactions({
    String q = '',
    HistoryRange range = HistoryRange.today,
    String? dateFrom,
    String? dateTo,
    HistoryCategoryFilter category = HistoryCategoryFilter.all,
    int limit = 100,
    int offset = 0,
  }) async =>
      const TransactionPage(
        totalCount: 0,
        groups: <TransactionDayGroup>[],
        integrity: IntegrityStatus(valid: true, checkedCount: 0, latestHash: ''),
      );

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
  Future<ProofUploadResult> uploadProof({
    required String filename,
    required Uint8List bytes,
  }) =>
      throw UnimplementedError();

  @override
  Future<CashflowTransaction> voidTransaction(int txId) =>
      throw UnimplementedError();
}

class _ShellFakeSettingsRepo implements SettingsRepository {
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

void main() {
  for (final skip in [false, true]) {
    testWidgets('Onboarding stays completed after reopening (skip: $skip)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = ThemeController(ThemeStorageService(prefs));
      await controller.load();

      QuickCashflowApp launch() => QuickCashflowApp(
        themeController: controller,
        ledgerRepository: _ShellFakeLedgerRepo(),
        settingsRepository: _ShellFakeSettingsRepo(),
        preferences: prefs,
      );

      await tester.pumpWidget(launch());
      await tester.pumpAndSettle();
      expect(find.text('Selamat datang di Q-Kasir'), findsOneWidget);

      if (skip) {
        await tester.tap(find.text('Lewati'));
      } else {
        await tester.tap(find.text('Lanjut'));
        await tester.pumpAndSettle();
        expect(find.text('Catat dan pantau transaksi'), findsOneWidget);

        await tester.drag(find.byType(PageView), const Offset(-290, 0));
        await tester.pumpAndSettle();
        expect(find.text('Tetap jalan tanpa internet'), findsOneWidget);
        await tester.tap(find.text('Mulai pakai Q-Kasir'));
      }
      await tester.pumpAndSettle();
      expect(find.byType(LedgerBottomNav), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await prefs.reload();
      await tester.pumpWidget(launch());
      await tester.pumpAndSettle();
      expect(find.byType(LedgerBottomNav), findsOneWidget);
      expect(find.text('Selamat datang di Q-Kasir'), findsNothing);
    });
  }

  testWidgets('LedgerAppBar toggles Light/Dark mode cleanly without overflow at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final controller = ThemeController(ThemeStorageService(prefs));
    await controller.load();

    var selectedTab = 0;

    await tester.pumpWidget(
      ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: controller.themeMode,
            home: StatefulBuilder(
              builder: (context, setState) {
                return Scaffold(
                  appBar: LedgerAppBar(
                    title: 'DASHBOARD',
                    isDark: controller.isDark,
                    onToggleTheme: controller.toggleTheme,
                  ),
                  body: const SingleChildScrollView(
                    padding: EdgeInsets.all(16),
                    child: AdaptiveKvBlock(
                      label: 'TARGET KAS KECIL: Rp 999.999.999.999',
                      value: '- Rp 999.999.999.999',
                      subtitle: 'Bersejajar vertikal di bawah label',
                    ),
                  ),
                  bottomNavigationBar: LedgerBottomNav(
                    currentIndex: selectedTab,
                    onTap: (idx) => setState(() => selectedTab = idx),
                  ),
                );
              },
            ),
          );
        },
      ),
    );

    expect(find.text('DASHBOARD'), findsNWidgets(2));
    expect(controller.isDark, isFalse);

    await tester.tap(find.byKey(const ValueKey('theme_toggle_button')));
    await tester.pumpAndSettle();
    expect(controller.isDark, isTrue);

    await tester.tap(find.text('PENCATATAN'));
    await tester.pumpAndSettle();
    expect(selectedTab, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'QuickCashflowApp omits server settings UI and switches system & bottom nav bars White <-> Black',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final controller = ThemeController(ThemeStorageService(prefs));
      await controller.load();

      await tester.pumpWidget(
        QuickCashflowApp(
          themeController: controller,
          ledgerRepository: _ShellFakeLedgerRepo(),
          settingsRepository: _ShellFakeSettingsRepo(),
        ),
      );
      await tester.pumpAndSettle();

      // Server settings button/dialogs must never be rendered in offline-only mode.
      expect(find.byKey(const ValueKey('server_settings_button')), findsNothing);
      expect(find.byIcon(Icons.dns_outlined), findsNothing);
      expect(find.byIcon(Icons.cloud_off_outlined), findsNothing);

      // Light mode: White system nav bar + White LedgerBottomNav.
      final lightNavContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(LedgerBottomNav),
              matching: find.byType(Container),
            )
            .first,
      );
      final lightDec = lightNavContainer.decoration! as BoxDecoration;
      expect(lightDec.color, const Color(0xFFFFFFFF));

      final lightRegions = tester
          .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .toList();
      expect(
        lightRegions.any(
          (r) =>
              r.value.systemNavigationBarColor == const Color(0xFFFFFFFF) &&
              r.value.systemNavigationBarIconBrightness == Brightness.dark,
        ),
        isTrue,
      );

      // Toggle Light -> Dark.
      await tester.tap(find.byKey(const ValueKey('theme_toggle_button')));
      await tester.pumpAndSettle();
      expect(controller.isDark, isTrue);

      // Dark mode: Black system nav bar + Black LedgerBottomNav.
      final darkNavContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(LedgerBottomNav),
              matching: find.byType(Container),
            )
            .first,
      );
      final darkDec = darkNavContainer.decoration! as BoxDecoration;
      expect(darkDec.color, const Color(0xFF000000));

      final darkRegions = tester
          .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
            find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .toList();
      expect(
        darkRegions.any(
          (r) =>
              r.value.systemNavigationBarColor == const Color(0xFF000000) &&
              r.value.systemNavigationBarIconBrightness == Brightness.light,
        ),
        isTrue,
      );
    },
  );
}
