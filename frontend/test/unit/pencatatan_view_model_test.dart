import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/pencatatan/view_models/pencatatan_view_model.dart';

class _FakePencatatanRepo implements LedgerRepository {
  CreateTransactionInput? lastCreated;
  int? lastVoidedId;
  int createCount = 0;
  bool uploadCalled = false;

  PencatatanSummary currentSummary = const PencatatanSummary(
    shiftLabel: 'SHIFT PAGI • KASIR 01',
    terminalId: '#ID-JKT-098',
    todayTxCount: 2,
    cashInTotalIdr: 50000,
    cashInCount: 1,
    qrisInTotalIdr: 25000,
    qrisInCount: 1,
    drawerCashIdr: 450000,
    qrisBalanceIdr: 320000,
    presets: <QuickPreset>[
      QuickPreset(
        id: 1,
        label: 'Paket A (Kopi Susu)',
        amountIdr: 10000,
        defaultMethod: PaymentMethod.cash,
      ),
    ],
    recentTransactions: <CashflowTransaction>[],
  );

  @override
  Future<PencatatanSummary> fetchPencatatan() async => currentSummary;

  @override
  Future<ProofUploadResult> uploadProof({
    required String filename,
    required Uint8List bytes,
  }) async {
    uploadCalled = true;
    return ProofUploadResult(
      filename: 'local_$filename',
      originalName: filename,
      sizeBytes: bytes.length,
      url: '/data/local/proofs/local_$filename',
    );
  }

  @override
  Future<CashflowTransaction> createTransaction(
    CreateTransactionInput input,
  ) async {
    createCount += 1;
    lastCreated = input;
    return CashflowTransaction(
      id: 99,
      txCode: 'TX-IN-20261112-0099',
      direction: input.direction,
      method: input.method,
      category: input.category,
      title: input.title,
      amountIdr: input.amountIdr,
      note: input.note,
      hasProof: input.proofFilename != null,
      proofFilename: input.proofFilename,
      status: input.direction == TransactionDirection.inflow ? 'LUNAS' : 'KELUAR',
      occurredAt: '2026-11-12T14:30:00+07:00',
    );
  }

  @override
  Future<CashflowTransaction> voidTransaction(int txId) async {
    lastVoidedId = txId;
    return const CashflowTransaction(
      id: 100,
      txCode: 'TX-OUT-20261112-0100',
      direction: TransactionDirection.outflow,
      method: PaymentMethod.cash,
      category: 'KOREKSI',
      title: 'Batal Paket A',
      amountIdr: 10000,
      note: '',
      status: 'KOREKSI',
      occurredAt: '2026-11-12T14:31:00+07:00',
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

class _FakeProofPicker implements ProofFilePicker {
  _FakeProofPicker(this.file);
  final PickedProofFile? file;

  @override
  Future<PickedProofFile?> pickImage() async => file;
}

void main() {
  group('PencatatanViewModel', () {
    test('commitPreset submits 1-tap preset and supports voidLastTransaction',
        () async {
      final repo = _FakePencatatanRepo();
      var mutatedCalls = 0;
      final vm = PencatatanViewModel(
        ledgerRepository: repo,
        onDataMutated: () => mutatedCalls += 1,
      );

      await vm.load();
      final preset = vm.summary!.presets.single;

      final tx = await vm.commitPreset(preset);
      expect(tx, isNotNull);
      expect(tx!.id, 99);
      expect(repo.createCount, 1);
      expect(repo.lastCreated!.category, 'PRESET');
      expect(repo.lastCreated!.amountIdr, 10000);
      expect(vm.canVoidLastPreset, isTrue);
      expect(mutatedCalls, 1);

      final voided = await vm.voidLastTransaction();
      expect(voided, isTrue);
      expect(repo.lastVoidedId, 99);
      expect(vm.canVoidLastPreset, isFalse);
      expect(mutatedCalls, 2);
    });

    test('submitManualTransaction uploads QRIS proof before creating entry',
        () async {
      final repo = _FakePencatatanRepo();
      final sampleProof = PickedProofFile(
        filename: 'bukti_qris.png',
        bytes: Uint8List.fromList(<int>[137, 80, 78, 71, 1, 2, 3, 4]),
      );
      final vm = PencatatanViewModel(
        ledgerRepository: repo,
        proofPicker: _FakeProofPicker(sampleProof),
      );
      await vm.load();

      final picked = await vm.pickProofImage();
      expect(picked, isNotNull);

      final created = await vm.submitManualTransaction(
        direction: TransactionDirection.inflow,
        method: PaymentMethod.qris,
        amountIdr: 85000,
        title: 'Pelanggan Meja 04',
        attachProof: true,
        proofFile: picked,
      );

      expect(created, isNotNull);
      expect(repo.uploadCalled, isTrue);
      expect(repo.lastCreated!.proofFilename, 'local_bukti_qris.png');
    });
  });
}
