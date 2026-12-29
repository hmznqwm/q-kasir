import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/view_models/riwayat_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/views/riwayat_screen.dart';
import 'package:quick_cashflow_ledger/ui/features/riwayat/widgets/integrity_hash_footer.dart';

class _RiwayatFixtureRepo implements LedgerRepository {
  bool tampered = false;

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
      totalCount: 142,
      groups: const <TransactionDayGroup>[
        TransactionDayGroup(
          date: '2026-11-12',
          label: '12 NOV 2026 • REKAP HARI INI',
          netTotalIdr: 999999999999,
          items: <CashflowTransaction>[
            CashflowTransaction(
              id: 14,
              txCode: 'TX-IN-20261112-8842',
              direction: TransactionDirection.inflow,
              method: PaymentMethod.qris,
              category: 'PENJUALAN',
              title: 'Meja 04 VIP Panjang',
              amountIdr: 999999999999,
              note: 'QRIS Statis',
              hasProof: true,
              proofUrl: '/data/local/proofs/demo.png',
              qrisRef: 'NOBU-9982-10821',
              qrisNspn: '93600523001',
              status: 'LUNAS',
              occurredAt: '2026-11-12T14:22:04+07:00',
            ),
            CashflowTransaction(
              id: 13,
              txCode: 'TX-OUT-20261112-8840',
              direction: TransactionDirection.outflow,
              method: PaymentMethod.cash,
              category: 'BELI_BAHAN',
              title: 'Beli Es Batu & Cup Plastik',
              amountIdr: 100000,
              note: 'Supplier',
              status: 'BELI BAHAN',
              occurredAt: '2026-11-12T11:15:02+07:00',
            ),
          ],
        ),
      ],
      integrity: tampered
          ? const IntegrityStatus(
              valid: false,
              checkedCount: 15,
              latestHash: 'bad000',
              brokenTxCode: 'TX-OUT-20261112-8840',
            )
          : const IntegrityStatus(
              valid: true,
              checkedCount: 15,
              latestHash: 'abcdef1234567890',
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
  for (final isDark in <bool>[false, true]) {
    testWidgets(
      'Riwayat stacks headers, rows, filters at 320px and opens QRIS proof modal safely (${isDark ? "Dark" : "Light"})',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final vm = RiwayatViewModel(
          ledgerRepository: _RiwayatFixtureRepo(),
        );
        await vm.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: isDark ? AppTheme.dark() : AppTheme.light(),
            home: Scaffold(
              body: RiwayatScreen(
                viewModel: vm,
                proofImageBuilder: (context, url) =>
                    const Text('PREVIEW GAMBAR BUKTI'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('142 CATATAN TERSIMPAN'), findsOneWidget);

        final dayLabelPos =
            tester.getTopLeft(find.text('12 NOV 2026 • REKAP HARI INI'));
        final dayNetPos =
            tester.getTopLeft(find.text('+ RP 999.999.999.999'));
        expect(dayNetPos.dy, greaterThan(dayLabelPos.dy));

        final rowCodePos =
            tester.getTopLeft(find.textContaining('TX-IN-20261112-8842'));
        final rowAmtPos =
            tester.getTopLeft(find.text('+ Rp 999.999.999.999'));
        expect(rowAmtPos.dy, greaterThan(rowCodePos.dy));

        expect(find.text('SEMUA'), findsOneWidget);
        expect(find.text('CASH'), findsOneWidget);
        expect(find.text('QRIS'), findsOneWidget);
        expect(find.text('TARIK'), findsOneWidget);

        // Date chips are clean (no square brackets) and sit on a single horizontal row
        expect(find.text('[ HARI INI ]'), findsNothing);
        expect(find.text('HARI INI'), findsOneWidget);
        expect(find.text('7 HARI'), findsOneWidget);
        expect(find.text('PILIH TANGGAL'), findsOneWidget);
        expect(find.text('SEMUA TANGGAL'), findsOneWidget);
        final hariIniY = tester.getCenter(find.text('HARI INI')).dy;
        expect(
          tester.getCenter(find.text('SEMUA TANGGAL')).dy,
          closeTo(hariIniY, 1.0),
        );

        // Category tabs are horizontally aligned on one row
        final semuaY = tester.getCenter(find.text('SEMUA')).dy;
        expect(tester.getCenter(find.text('TARIK')).dy, closeTo(semuaY, 1.0));

        // Integrity Hash footer is hidden from the Riwayat screen
        expect(find.text('INTEGRITAS HASH SHA-256'), findsNothing);

        // Tapping a transaction WITHOUT proof does not open the proof modal
        await tester.ensureVisible(find.text('Beli Es Batu & Cup Plastik'));
        await tester.tap(find.text('Beli Es Batu & Cup Plastik'));
        await tester.pumpAndSettle();
        expect(find.text('BUKTI BAYAR QRIS'), findsNothing);

        // Tapping the transaction row body/title (with proof) opens the proof modal
        await tester.ensureVisible(find.text('Meja 04 VIP Panjang'));
        await tester.tap(find.text('Meja 04 VIP Panjang'));
        await tester.pumpAndSettle();

        expect(find.text('BUKTI BAYAR QRIS'), findsOneWidget);
        expect(find.text('NOBU-9982-10821'), findsOneWidget);
        expect(find.text('93600523001'), findsOneWidget);
        expect(find.text('PREVIEW GAMBAR BUKTI'), findsOneWidget);

        await tester.tap(find.text('TUTUP'));
        await tester.pumpAndSettle();
        expect(find.text('BUKTI BAYAR QRIS'), findsNothing);

        // Tapping the BUKTI badge also opens the proof modal cleanly
        await tester.ensureVisible(find.text('BUKTI'));
        await tester.tap(find.text('BUKTI'));
        await tester.pumpAndSettle();

        expect(find.text('BUKTI BAYAR QRIS'), findsOneWidget);
        expect(find.text('PREVIEW GAMBAR BUKTI'), findsOneWidget);
      },
    );
  }

  testWidgets('IntegrityHashFooter renders valid and tampered alert cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Column(
            children: [
              IntegrityHashFooter(
                integrity: IntegrityStatus(
                  valid: true,
                  checkedCount: 15,
                  latestHash: '1234567890abcdef',
                ),
              ),
              IntegrityHashFooter(
                integrity: IntegrityStatus(
                  valid: false,
                  checkedCount: 15,
                  latestHash: 'bad000',
                  brokenTxCode: 'TX-OUT-20261112-8840',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('INTEGRITAS HASH SHA-256'), findsNWidgets(2));
    expect(find.textContaining('VALID'), findsWidgets);
    expect(find.textContaining('TIDAK VALID'), findsOneWidget);
    expect(find.textContaining('TX-OUT-20261112-8840'), findsOneWidget);
  });
}
