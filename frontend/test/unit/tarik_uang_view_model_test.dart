import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:quick_cashflow_ledger/ui/features/tarik_uang/view_models/tarik_uang_view_model.dart';

class _FakeWithdrawRepo implements LedgerRepository {
  int? lastAmount;
  PaymentMethod? lastMethod;
  WithdrawalCategory? lastCategory;
  String? lastNote;
  Exception? nextError;

  @override
  Future<WithdrawalReceipt> createWithdrawal({
    required int amountIdr,
    PaymentMethod method = PaymentMethod.cash,
    WithdrawalCategory category = WithdrawalCategory.operasionalLain,
    String note = '',
  }) async {
    if (nextError != null) {
      throw nextError!;
    }
    lastAmount = amountIdr;
    lastMethod = method;
    lastCategory = category;
    lastNote = note;
    final prev = method == PaymentMethod.qris ? 320000 : 450000;
    return WithdrawalReceipt(
      transaction: CashflowTransaction(
        id: 50,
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
      remainingDrawerCashIdr: prev - amountIdr,
    );
  }

  @override
  Future<CashflowTransaction> createTransaction(CreateTransactionInput input) =>
      throw UnimplementedError();

  @override
  Future<DashboardSummary> fetchDashboard() => throw UnimplementedError();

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
  group('TarikUangViewModel', () {
    test('handles preset amounts, backspace, SEMUA KAS, and validation', () {
      final repo = _FakeWithdrawRepo();
      final vm = TarikUangViewModel(
        ledgerRepository: repo,
        initialDrawerCashIdr: 450000,
      );

      expect(vm.amountIdr, 0);
      expect(vm.isValidAmount, isFalse);

      vm.selectPresetAmount(100000);
      expect(vm.amountIdr, 100000);
      expect(vm.estimatedRemainingIdr, 350000);
      expect(vm.isValidAmount, isTrue);

      vm.backspaceDigit();
      expect(vm.amountIdr, 10000);

      vm.selectAllCash();
      expect(vm.amountIdr, 450000);
      expect(vm.estimatedRemainingIdr, 0);

      vm.setAmountFromText('500000');
      expect(vm.exceedsDrawer, isTrue);
      expect(vm.isValidAmount, isFalse);
    });

    test('submits withdrawal receipt and notifies success callback', () async {
      final repo = _FakeWithdrawRepo();
      WithdrawalReceipt? capturedReceipt;
      final vm = TarikUangViewModel(
        ledgerRepository: repo,
        initialDrawerCashIdr: 450000,
        onWithdrawalSuccess: (receipt) => capturedReceipt = receipt,
      );

      vm
        ..selectPresetAmount(100000)
        ..setCategory(WithdrawalCategory.setorBank)
        ..setNote('Setor sore');

      final receipt = await vm.submit();
      expect(receipt, isNotNull);
      expect(receipt!.remainingDrawerCashIdr, 350000);
      expect(capturedReceipt?.transaction.txCode, 'TX-OUT-20261112-8843');
      expect(repo.lastMethod, PaymentMethod.cash);
      expect(repo.lastCategory, WithdrawalCategory.setorBank);
      expect(repo.lastNote, 'Setor sore');
      expect(vm.drawerCashIdr, 350000);
    });

    test('switches withdrawal source between CASH and QRIS balances', () async {
      final repo = _FakeWithdrawRepo();
      final vm = TarikUangViewModel(
        ledgerRepository: repo,
        initialDrawerCashIdr: 450000,
        initialQrisBalanceIdr: 320000,
      );

      expect(vm.selectedMethod, PaymentMethod.cash);
      expect(vm.availableBalanceIdr, 450000);

      vm.setMethod(PaymentMethod.qris);
      expect(vm.selectedMethod, PaymentMethod.qris);
      expect(vm.availableBalanceIdr, 320000);

      vm.selectAllCash();
      expect(vm.amountIdr, 320000);
      expect(vm.estimatedRemainingIdr, 0);
      expect(vm.isValidAmount, isTrue);

      vm.selectPresetAmount(100000);
      final receipt = await vm.submit();
      expect(receipt, isNotNull);
      expect(repo.lastMethod, PaymentMethod.qris);
      expect(vm.qrisBalanceIdr, 220000);
      expect(vm.drawerCashIdr, 450000);
    });
  });
}
