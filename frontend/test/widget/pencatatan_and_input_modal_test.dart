import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/core/theme/app_theme.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/view_models/pencatatan_view_model.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/views/pencatatan_screen.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/widgets/input_transaksi_sheet.dart';

class _ExtremePencatatanRepo implements LedgerRepository {
  CreateTransactionInput? lastCreated;
  int? lastVoidedId;

  @override
  Future<PencatatanSummary> fetchPencatatan() async {
    return const PencatatanSummary(
      shiftLabel: 'SHIFT PAGI • KASIR 01',
      terminalId: '#ID-JKT-098',
      todayTxCount: 42,
      cashInTotalIdr: 999999999999,
      cashInCount: 24,
      qrisInTotalIdr: 125450000,
      qrisInCount: 18,
      drawerCashIdr: 999999999999,
      qrisBalanceIdr: 125450000,
      presets: <QuickPreset>[
        QuickPreset(
          id: 1,
          label: 'Paket A (Kopi Susu)',
          amountIdr: 10000,
          defaultMethod: PaymentMethod.cash,
        ),
        QuickPreset(
          id: 2,
          label: 'Paket B (Kopi + Toast)',
          amountIdr: 15000,
          defaultMethod: PaymentMethod.cash,
        ),
      ],
      recentTransactions: <CashflowTransaction>[
        CashflowTransaction(
          id: 14,
          txCode: 'TX-IN-20261112-0014',
          direction: TransactionDirection.inflow,
          method: PaymentMethod.qris,
          category: 'PENJUALAN',
          title: 'Pelanggan Meja 04 VIP Panjang',
          amountIdr: 999999999999,
          note: 'QRIS Statis',
          hasProof: true,
          status: 'LUNAS',
          occurredAt: '2026-11-12T14:22:04+07:00',
        ),
      ],
    );
  }

  @override
  Future<CashflowTransaction> createTransaction(
    CreateTransactionInput input,
  ) async {
    lastCreated = input;
    return CashflowTransaction(
      id: 77,
      txCode: 'TX-IN-20261112-0077',
      direction: input.direction,
      method: input.method,
      category: input.category,
      title: input.title,
      amountIdr: input.amountIdr,
      note: input.note,
      hasProof: input.proofFilename != null,
      status: input.direction == TransactionDirection.inflow ? 'LUNAS' : 'KELUAR',
      occurredAt: '2026-11-12T14:40:00+07:00',
    );
  }

  @override
  Future<ProofUploadResult> uploadProof({
    required String filename,
    required Uint8List bytes,
  }) async {
    return ProofUploadResult(
      filename: 'local_$filename',
      originalName: filename,
      sizeBytes: bytes.length,
      url: '/data/local/proofs/local_$filename',
    );
  }

  @override
  Future<CashflowTransaction> voidTransaction(int txId) async {
    lastVoidedId = txId;
    return const CashflowTransaction(
      id: 78,
      txCode: 'TX-OUT-20261112-0078',
      direction: TransactionDirection.outflow,
      method: PaymentMethod.cash,
      category: 'KOREKSI',
      title: 'Batal Preset',
      amountIdr: 10000,
      note: '',
      status: 'KOREKSI',
      occurredAt: '2026-11-12T14:41:00+07:00',
    );
  }

  @override
  Future<DashboardSummary> fetchDashboard() => throw UnimplementedError();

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
  Future<WithdrawalReceipt> createWithdrawal({
    required int amountIdr,
    PaymentMethod method = PaymentMethod.cash,
    WithdrawalCategory category = WithdrawalCategory.operasionalLain,
    String note = '',
  }) =>
      throw UnimplementedError();
}

class _StubProofPicker implements ProofFilePicker {
  @override
  Future<PickedProofFile?> pickImage() async {
    return PickedProofFile(
      filename: 'bukti_transfer_2405.png',
      bytes: Uint8List.fromList(<int>[137, 80, 78, 71, 10, 20, 30, 40]),
    );
  }
}

void main() {
  for (final isDark in <bool>[false, true]) {
    testWidgets(
      'Pencatatan stacks KAS TUNAI over QRIS STATIS, omits shift & presets, and opens modal at 320px (${isDark ? "Dark" : "Light"})',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final repo = _ExtremePencatatanRepo();
        final vm = PencatatanViewModel(
          ledgerRepository: repo,
          proofPicker: _StubProofPicker(),
        );
        await vm.load();

        await tester.pumpWidget(
          MaterialApp(
            theme: isDark ? AppTheme.dark() : AppTheme.light(),
            home: Scaffold(
              body: PencatatanScreen(
                viewModel: vm,
                proofImageBuilder: (context, url) =>
                    const Text('PREVIEW GAMBAR SESI'),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.textContaining('SHIFT PAGI'), findsNothing);
        expect(find.text('PRESETS INPUT CEPAT'), findsNothing);
        expect(find.text('Paket A (Kopi Susu)'), findsNothing);

        final headerPos =
            tester.getTopLeft(find.text('RINGKASAN INPUT HARI INI'));
        final countPos = tester.getTopLeft(find.text('42 Transaksi'));
        expect(countPos.dy, greaterThan(headerPos.dy));

        final cashTitlePos = tester.getTopLeft(find.text('KAS TUNAI'));
        final qrisTitlePos = tester.getTopLeft(find.text('QRIS STATIS'));
        expect(qrisTitlePos.dy, greaterThan(cashTitlePos.dy));

        final rowTitlePos =
            tester.getTopLeft(find.text('Pelanggan Meja 04 VIP Panjang'));
        final rowAmountPos =
            tester.getTopLeft(find.text('+ Rp 999.999.999.999'));
        expect(rowAmountPos.dy, greaterThan(rowTitlePos.dy));

        // Tapping a session entry that has proof opens the proof modal
        await tester.ensureVisible(find.text('Pelanggan Meja 04 VIP Panjang'));
        await tester.tap(find.text('Pelanggan Meja 04 VIP Panjang'));
        await tester.pumpAndSettle();
        expect(find.text('PREVIEW GAMBAR SESI'), findsOneWidget);
        await tester.tap(find.text('TUTUP'));
        await tester.pumpAndSettle();

        expect(find.text('TAMBAH TRANSAKSI'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        expect(find.text('INPUT TRANSAKSI'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'InputTransaksiSheet renders aligned full-width segments, single-row chips without brackets at 320px, and enforces QRIS proof validation',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var submitted = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: InputTransaksiSheet(
                drawerCashIdr: 450000,
                qrisBalanceIdr: 320000,
                onPickProof: () => _StubProofPicker().pickImage(),
                onSubmit: ({
                  required TransactionDirection direction,
                  required PaymentMethod method,
                  required int amountIdr,
                  required String title,
                  required String note,
                  required bool attachProof,
                  PickedProofFile? proofFile,
                }) async {
                  submitted = true;
                  return true;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('PEMASUKAN'), findsOneWidget);
      expect(find.text('PENGELUARAN'), findsOneWidget);
      expect(find.text('CASH'), findsOneWidget);
      expect(find.text('QRIS'), findsOneWidget);
      expect(find.text('[+] PEMASUKAN'), findsNothing);
      expect(find.text('[-] PENGELUARAN'), findsNothing);
      expect(find.text('[ CASH ]'), findsNothing);
      expect(find.text('[ QRIS ]'), findsNothing);
      expect(find.text('IDR (PAS)'), findsNothing);

      // Verify PEMASUKAN/PENGELUARAN and CASH/QRIS pairs align equally full-width
      final pemRect = tester.getRect(find.text('PEMASUKAN'));
      final pengRect = tester.getRect(find.text('PENGELUARAN'));
      final cashRect = tester.getRect(find.text('CASH'));
      final qrisRect = tester.getRect(find.text('QRIS'));
      expect(pemRect.center.dy, closeTo(pengRect.center.dy, 1.0));
      expect(cashRect.center.dy, closeTo(qrisRect.center.dy, 1.0));
      expect(pemRect.center.dx, closeTo(cashRect.center.dx, 2.0));
      expect(pengRect.center.dx, closeTo(qrisRect.center.dx, 2.0));

      // All 4 smart nominal chips must remain on one single horizontal row at 320px
      final chip10 = tester.getCenter(find.text('+10.000')).dy;
      expect(tester.getCenter(find.text('+20.000')).dy, closeTo(chip10, 1.0));
      expect(tester.getCenter(find.text('+50.000')).dy, closeTo(chip10, 1.0));
      expect(tester.getCenter(find.text('+100.000')).dy, closeTo(chip10, 1.0));

      await tester.tap(find.text('PENGELUARAN'));
      await tester.pumpAndSettle();
      expect(find.textContaining('MAKS SALDO CASH: Rp 450.000'), findsOneWidget);

      await tester.tap(find.text('QRIS'));
      await tester.pumpAndSettle();
      expect(find.textContaining('MAKS SALDO QRIS: Rp 320.000'), findsOneWidget);

      await tester.tap(find.text('PEMASUKAN'));
      await tester.pumpAndSettle();

      // Entering raw digits formats live with thousand dots; chip adds onto formatted amount
      await tester.enterText(find.byType(TextField).first, '150000');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '150.000',
      );

      await tester.tap(find.text('+20.000'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        '170.000',
      );

      // Default QRIS inflow checks "SERTAKAN BUKTI TRANSFER"; submit without image -> validation message
      final submitFinder = find.text('SIMPAN TRANSAKSI');
      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();
      expect(submitted, isFalse);
      expect(find.textContaining('Mohon pilih foto bukti'), findsOneWidget);

      // Pick image -> metadata on top, action buttons stacked below -> submit succeeds
      final pickBtn = find.text('PILIH FOTO');
      final cameraBtn = find.text('KAMERA');
      expect(cameraBtn, findsOneWidget);
      await tester.ensureVisible(pickBtn);
      await tester.tap(pickBtn);
      await tester.pumpAndSettle();

      final filePos = tester.getTopLeft(find.text('bukti_transfer_2405.png'));
      final changePos = tester.getTopLeft(find.text('UBAH'));
      expect(changePos.dy, greaterThan(filePos.dy));

      await tester.ensureVisible(submitFinder);
      await tester.tap(submitFinder);
      await tester.pumpAndSettle();
      expect(submitted, isTrue);
    },
  );
}
