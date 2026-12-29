import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quick_cashflow_ledger/data/repositories/sqlite_ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/repositories/sqlite_settings_repository.dart';
import 'package:quick_cashflow_ledger/data/services/hash_chain_service.dart';
import 'package:quick_cashflow_ledger/data/services/local_database.dart';
import 'package:quick_cashflow_ledger/data/services/local_proof_storage.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late Directory tempDir;
  late LocalDatabase localDb;
  late LocalProofStorage proofStorage;
  late SqliteLedgerRepository ledgerRepo;
  late SqliteSettingsRepository settingsRepo;
  late DateTime currentNow;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('kasir_offline_test_');
    currentNow = DateTime(2026, 11, 12, 10, 30);
    localDb = await LocalDatabase.openAtPath(
      p.join(tempDir.path, 'ledger.db'),
      factory: databaseFactoryFfi,
      nowProvider: () => currentNow,
    );
    proofStorage = LocalProofStorage(Directory(p.join(tempDir.path, 'proofs')));
    ledgerRepo = SqliteLedgerRepository(
      database: localDb,
      proofStorage: proofStorage,
      nowProvider: () => currentNow,
    );
    settingsRepo = SqliteSettingsRepository(
      database: localDb,
      nowProvider: () => currentNow,
    );
  });

  tearDown(() async {
    await localDb.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Offline SQLite Initialization & Accounting', () {
    test('starts with Rp 0 balances, 4 quick presets, and valid empty chain',
        () async {
      final dashboard = await ledgerRepo.fetchDashboard();
      expect(dashboard.drawerCashIdr, 0);
      expect(dashboard.qrisBalanceIdr, 0);
      expect(dashboard.weeklyGrossRevenueIdr, 0);
      expect(dashboard.targetKasKecilIdr, 500000);
      expect(dashboard.drawerDeltaIdr, -500000);
      expect(dashboard.todayTxCount, 0);
      expect(dashboard.trend7Days.length, 7);
      expect(dashboard.trend7Days.last.isToday, isTrue);
      expect(dashboard.integrity.valid, isTrue);
      expect(dashboard.integrity.checkedCount, 0);
      expect(dashboard.integrity.latestHash, HashChainService.genesisHash);

      final pencatatan = await ledgerRepo.fetchPencatatan();
      expect(pencatatan.presets.length, 4);
      expect(pencatatan.recentTransactions, isEmpty);
    });

    test('records cash/QRIS inflows, saves local proof image, and updates 7d trend',
        () async {
      final pngBytes = Uint8List.fromList(<int>[
        137, 80, 78, 71, 13, 10, 26, 10, // PNG signature
        0, 0, 0, 13, 73, 72, 68, 82,
      ]);
      final uploaded = await ledgerRepo.uploadProof(
        filename: 'bukti_qris.png',
        bytes: pngBytes,
      );
      expect(File(uploaded.url).existsSync(), isTrue);

      await ledgerRepo.createTransaction(
        const CreateTransactionInput(
          direction: TransactionDirection.inflow,
          method: PaymentMethod.cash,
          category: 'PRESET',
          title: 'Paket A (Kopi Susu)',
          amountIdr: 100000,
        ),
      );
      final qrisTx = await ledgerRepo.createTransaction(
        CreateTransactionInput(
          direction: TransactionDirection.inflow,
          method: PaymentMethod.qris,
          title: 'Meja 04',
          amountIdr: 85000,
          proofFilename: uploaded.filename,
          proofOriginalName: uploaded.originalName,
          proofSizeBytes: uploaded.sizeBytes,
        ),
      );

      expect(qrisTx.hasProof, isTrue);
      expect(qrisTx.qrisNspn, '93600523001');
      expect(qrisTx.proofUrl, isNotNull);
      expect(File(qrisTx.proofUrl!).existsSync(), isTrue);

      final dashboard = await ledgerRepo.fetchDashboard();
      expect(dashboard.drawerCashIdr, 100000);
      expect(dashboard.qrisBalanceIdr, 85000);
      expect(dashboard.weeklyGrossRevenueIdr, 185000);
      expect(dashboard.todayTxCount, 2);
      expect(dashboard.todayAverageIdr, 92500);
      expect(dashboard.integrity.valid, isTrue);
      expect(dashboard.integrity.checkedCount, 2);
    });

    test('rejects invalid proof format and excessive cash withdrawal',
        () async {
      await expectLater(
        () => ledgerRepo.uploadProof(
          filename: 'malware.exe',
          bytes: Uint8List.fromList(<int>[1, 2, 3, 4]),
        ),
        throwsA(isA<LedgerException>()),
      );

      await expectLater(
        () => ledgerRepo.createWithdrawal(
          amountIdr: 50000,
          category: WithdrawalCategory.beliBahan,
          note: 'Empty drawer',
        ),
        throwsA(isA<LedgerException>()),
      );
    });

    test('supports withdrawal, void KOREKSI, settings update, and history filters',
        () async {
      await ledgerRepo.createTransaction(
        const CreateTransactionInput(
          direction: TransactionDirection.inflow,
          method: PaymentMethod.cash,
          title: 'Modal Kasir',
          amountIdr: 100000,
        ),
      );
      final presetTx = await ledgerRepo.createTransaction(
        const CreateTransactionInput(
          direction: TransactionDirection.inflow,
          method: PaymentMethod.cash,
          category: 'PRESET',
          title: 'Paket B',
          amountIdr: 150000,
        ),
      );

      final receipt = await ledgerRepo.createWithdrawal(
        amountIdr: 50000,
        category: WithdrawalCategory.beliBahan,
        note: 'Beli es batu',
      );
      expect(receipt.previousDrawerCashIdr, 250000);
      expect(receipt.remainingDrawerCashIdr, 200000);

      final voided = await ledgerRepo.voidTransaction(presetTx.id);
      expect(voided.category, 'KOREKSI');
      expect(voided.direction, TransactionDirection.outflow);

      final afterVoid = await ledgerRepo.fetchDashboard();
      expect(afterVoid.drawerCashIdr, 50000);
      expect(afterVoid.weeklyGrossRevenueIdr, 100000);

      await settingsRepo.updateTargetKasKecil(750000);
      final updatedDash = await ledgerRepo.fetchDashboard();
      expect(updatedDash.targetKasKecilIdr, 750000);

      final page = await ledgerRepo.fetchTransactions(
        q: 'es batu',
        category: HistoryCategoryFilter.tarik,
      );
      expect(page.totalCount, 1);
      expect(page.groups.single.items.length, 1);

      final tarikAllPage = await ledgerRepo.fetchTransactions(
        category: HistoryCategoryFilter.tarik,
      );
      expect(tarikAllPage.totalCount, 2);

      // QRIS inflow followed by QRIS withdrawal only affects QRIS balance
      await ledgerRepo.createTransaction(
        const CreateTransactionInput(
          direction: TransactionDirection.inflow,
          method: PaymentMethod.qris,
          title: 'Penjualan QRIS Uji',
          amountIdr: 120000,
        ),
      );
      final qrisReceipt = await ledgerRepo.createWithdrawal(
        amountIdr: 70000,
        method: PaymentMethod.qris,
      );
      expect(qrisReceipt.transaction.method, PaymentMethod.qris);
      expect(qrisReceipt.previousDrawerCashIdr, 120000);
      expect(qrisReceipt.remainingDrawerCashIdr, 50000);

      final afterQrisWithdraw = await ledgerRepo.fetchDashboard();
      expect(afterQrisWithdraw.drawerCashIdr, 50000);
      expect(afterQrisWithdraw.qrisBalanceIdr, 50000);

      await expectLater(
        () => ledgerRepo.createWithdrawal(
          amountIdr: 60000,
          method: PaymentMethod.qris,
        ),
        throwsA(isA<LedgerException>()),
      );
    });

    test('detects SHA-256 tampering and blocks further writes', () async {
      await ledgerRepo.createTransaction(
        const CreateTransactionInput(
          direction: TransactionDirection.inflow,
          method: PaymentMethod.cash,
          title: 'Initial',
          amountIdr: 50000,
        ),
      );

      final db = await localDb.database;
      await db.rawUpdate(
        'UPDATE transactions SET amount_idr = 999999 WHERE id = 1',
      );

      final dash = await ledgerRepo.fetchDashboard();
      expect(dash.integrity.valid, isFalse);
      expect(dash.integrity.brokenTxCode, isNotNull);

      await expectLater(
        () => ledgerRepo.createTransaction(
          const CreateTransactionInput(
            direction: TransactionDirection.inflow,
            method: PaymentMethod.cash,
            title: 'Should fail',
            amountIdr: 10000,
          ),
        ),
        throwsA(isA<LedgerException>()),
      );
    });
  });
}

