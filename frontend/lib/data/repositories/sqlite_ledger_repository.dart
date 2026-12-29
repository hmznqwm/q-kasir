import 'dart:typed_data';

import 'package:quick_cashflow_ledger/core/utils/date_formatter.dart';
import 'package:quick_cashflow_ledger/data/repositories/ledger_repository.dart';
import 'package:quick_cashflow_ledger/data/services/hash_chain_service.dart';
import 'package:quick_cashflow_ledger/data/services/local_database.dart';
import 'package:quick_cashflow_ledger/data/services/local_proof_storage.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';
import 'package:quick_cashflow_ledger/domain/models/dashboard_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/pencatatan_summary.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';
import 'package:quick_cashflow_ledger/domain/models/withdrawal_receipt.dart';
import 'package:sqflite/sqflite.dart';

/// Offline SQLite-backed [LedgerRepository] storing all cashflow data on device.
class SqliteLedgerRepository implements LedgerRepository {
  /// Creates a [SqliteLedgerRepository].
  SqliteLedgerRepository({
    required this.database,
    required this.proofStorage,
    DateTime Function()? nowProvider,
    HashChainService? hashService,
  })  : _nowProvider = nowProvider ?? defaultNowWib,
        _hashService = hashService ?? const HashChainService();

  /// Local SQLite database manager.
  final LocalDatabase database;

  /// Local filesystem storage for QRIS proof images.
  final LocalProofStorage proofStorage;

  final DateTime Function() _nowProvider;
  final HashChainService _hashService;

  static const List<String> _monthsShort = <String>[
    '',
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MEI',
    'JUN',
    'JUL',
    'AGU',
    'SEP',
    'OKT',
    'NOV',
    'DES',
  ];

  static const Map<WithdrawalCategory, String> _withdrawalTitles =
      <WithdrawalCategory, String>{
    WithdrawalCategory.beliBahan: 'Beli Bahan / Kulakan',
    WithdrawalCategory.setorBank: 'Setor Bank / Owner',
    WithdrawalCategory.operasionalLain: 'Operasional Lain',
  };

  @override
  Future<DashboardSummary> fetchDashboard() async {
    final db = await database.database;
    final now = _nowProvider();
    final today = DateTime(now.year, now.month, now.day);
    final start7d = today.subtract(const Duration(days: 6));

    final settingsRow = await _fetchSettingsRow(db);
    final rows = await _fetchAllTransactionRows(db);
    final integrity = _hashService.verifyChain(rows);
    final voidedCodes = _voidedCodeSet(rows);

    var drawerCash = 0;
    var qrisBalance = 0;
    var todayGrossIn = 0;
    var todayTxCount = 0;
    final dailyTotals = <DateTime, int>{
      for (var i = 0; i < 7; i++) start7d.add(Duration(days: i)): 0,
    };

    for (final row in rows) {
      final amount = (row['amount_idr'] as num).toInt();
      final isIn = row['direction'] == 'IN';
      final signed = isIn ? amount : -amount;
      if (row['method'] == 'CASH') {
        drawerCash += signed;
      } else {
        qrisBalance += signed;
      }

      if (_isActiveGrossSale(row, voidedCodes)) {
        final rowDay = _rowWibDate('${row['occurred_at']}');
        if (dailyTotals.containsKey(rowDay)) {
          dailyTotals[rowDay] = dailyTotals[rowDay]! + amount;
        }
        if (rowDay == today) {
          todayGrossIn += amount;
          todayTxCount += 1;
        }
      }
    }

    final sortedDays = dailyTotals.keys.toList()..sort();
    final trendPoints = sortedDays.map((day) {
      return DailyRevenuePoint(
        date: _formatIsoDate(day),
        dayLabel: DateFormatter.formatShortDay(day),
        totalInIdr: dailyTotals[day] ?? 0,
        isToday: day == today,
      );
    }).toList();

    final weeklyRevenue = trendPoints.fold<int>(
      0,
      (sum, point) => sum + point.totalInIdr,
    );
    final target = (settingsRow['target_kas_kecil_idr'] as num).toInt();
    final todayAvg = todayTxCount > 0 ? todayGrossIn ~/ todayTxCount : 0;

    return DashboardSummary(
      merchantName: '${settingsRow['merchant_name'] ?? 'Quick Cashflow POS'}',
      shiftLabel: '${settingsRow['shift_label'] ?? ''}',
      terminalId: '${settingsRow['terminal_id'] ?? ''}',
      currentDateLabel: DateFormatter.formatHeaderDate(today),
      drawerCashIdr: drawerCash,
      targetKasKecilIdr: target,
      drawerDeltaIdr: drawerCash - target,
      qrisBalanceIdr: qrisBalance,
      weeklyGrossRevenueIdr: weeklyRevenue,
      todayTxCount: todayTxCount,
      todayAverageIdr: todayAvg,
      todayGrossInIdr: todayGrossIn,
      trend7Days: trendPoints,
      integrity: integrity,
    );
  }

  @override
  Future<PencatatanSummary> fetchPencatatan() async {
    final db = await database.database;
    final now = _nowProvider();
    final today = DateTime(now.year, now.month, now.day);

    final settingsRow = await _fetchSettingsRow(db);
    final presetRows = await db.query(
      'quick_presets',
      orderBy: 'sort_order ASC, id ASC',
    );
    final rows = await _fetchAllTransactionRows(db);
    final voidedCodes = _voidedCodeSet(rows);

    var drawerCash = 0;
    var qrisBalance = 0;
    var cashInTotal = 0;
    var cashInCount = 0;
    var qrisInTotal = 0;
    var qrisInCount = 0;
    final todayRows = <Map<String, Object?>>[];

    for (final row in rows) {
      final amount = (row['amount_idr'] as num).toInt();
      final isIn = row['direction'] == 'IN';
      final signed = isIn ? amount : -amount;
      if (row['method'] == 'CASH') {
        drawerCash += signed;
      } else {
        qrisBalance += signed;
      }

      if (_rowWibDate('${row['occurred_at']}') == today) {
        todayRows.add(row);
        if (_isActiveGrossSale(row, voidedCodes)) {
          if (row['method'] == 'CASH') {
            cashInTotal += amount;
            cashInCount += 1;
          } else {
            qrisInTotal += amount;
            qrisInCount += 1;
          }
        }
      }
    }

    final recentDesc = todayRows.reversed.take(25).map((r) {
      return _rowToTransaction(r, voidedCodes);
    }).toList();

    final presets = presetRows.map((p) {
      return QuickPreset(
        id: (p['id'] as num).toInt(),
        label: '${p['label'] ?? ''}',
        amountIdr: (p['amount_idr'] as num).toInt(),
        defaultMethod: PaymentMethod.fromApi('${p['default_method'] ?? 'CASH'}'),
      );
    }).toList();

    return PencatatanSummary(
      shiftLabel: '${settingsRow['shift_label'] ?? ''}',
      terminalId: '${settingsRow['terminal_id'] ?? ''}',
      todayTxCount: cashInCount + qrisInCount,
      cashInTotalIdr: cashInTotal,
      cashInCount: cashInCount,
      qrisInTotalIdr: qrisInTotal,
      qrisInCount: qrisInCount,
      drawerCashIdr: drawerCash,
      qrisBalanceIdr: qrisBalance,
      presets: presets,
      recentTransactions: recentDesc,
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
    final db = await database.database;
    final now = _nowProvider();
    final today = DateTime(now.year, now.month, now.day);
    final rows = await _fetchAllTransactionRows(db);
    final integrity = _hashService.verifyChain(rows);
    final voidedCodes = _voidedCodeSet(rows);

    DateTime? startDate;
    DateTime? endDate;
    switch (range) {
      case HistoryRange.today:
        startDate = today;
        endDate = today;
      case HistoryRange.week:
        startDate = today.subtract(const Duration(days: 6));
        endDate = today;
      case HistoryRange.custom:
        if (dateFrom != null && dateFrom.isNotEmpty) {
          startDate = _parseDateOnly(dateFrom);
          endDate = (dateTo != null && dateTo.isNotEmpty)
              ? _parseDateOnly(dateTo)
              : startDate;
        }
      case HistoryRange.all:
        break;
    }

    final query = q.trim().toLowerCase();
    final filtered = <Map<String, Object?>>[];
    for (final row in rows.reversed) {
      final rowDay = _rowWibDate('${row['occurred_at']}');
      if (startDate != null && rowDay.isBefore(startDate)) {
        continue;
      }
      if (endDate != null && rowDay.isAfter(endDate)) {
        continue;
      }

      if (category == HistoryCategoryFilter.cash && row['method'] != 'CASH') {
        continue;
      }
      if (category == HistoryCategoryFilter.qris && row['method'] != 'QRIS') {
        continue;
      }
      if (category == HistoryCategoryFilter.tarik && row['direction'] != 'OUT') {
        continue;
      }

      if (query.isNotEmpty) {
        final amount = (row['amount_idr'] as num).toInt();
        final haystack = <String>[
          '${row['tx_code'] ?? ''}',
          '${row['title'] ?? ''}',
          '${row['note'] ?? ''}',
          '${row['qris_ref'] ?? ''}',
          '$amount',
          _formatDotThousands(amount),
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) {
          continue;
        }
      }

      filtered.add(row);
    }

    final totalCount = filtered.length;
    final safeOffset = offset < 0 ? 0 : offset;
    final paged = safeOffset >= totalCount
        ? const <Map<String, Object?>>[]
        : filtered.skip(safeOffset).take(limit).toList();

    final groupedMap = <DateTime, List<Map<String, Object?>>>{};
    for (final row in paged) {
      final day = _rowWibDate('${row['occurred_at']}');
      groupedMap.putIfAbsent(day, () => <Map<String, Object?>>[]).add(row);
    }

    final sortedDays = groupedMap.keys.toList()
      ..sort((a, b) => b.compareTo(a));
    final groups = sortedDays.map((day) {
      final dayItems = groupedMap[day]!;
      final netTotal = dayItems.fold<int>(0, (sum, r) {
        final amount = (r['amount_idr'] as num).toInt();
        return sum + (r['direction'] == 'IN' ? amount : -amount);
      });
      return TransactionDayGroup(
        date: _formatIsoDate(day),
        label: _formatDayGroupLabel(day, today),
        netTotalIdr: netTotal,
        items: dayItems.map((r) => _rowToTransaction(r, voidedCodes)).toList(),
      );
    }).toList();

    return TransactionPage(
      totalCount: totalCount,
      groups: groups,
      integrity: integrity,
    );
  }

  @override
  Future<ProofUploadResult> uploadProof({
    required String filename,
    required Uint8List bytes,
  }) {
    return proofStorage.saveProof(originalName: filename, bytes: bytes);
  }

  @override
  Future<CashflowTransaction> createTransaction(
    CreateTransactionInput input,
  ) async {
    if (input.amountIdr <= 0) {
      throw const LedgerException(
        'Nominal transaksi harus lebih dari Rp 0.',
        code: 'INVALID_AMOUNT',
      );
    }

    final now = _nowProvider();
    final occurredAt = formatWibIso(now);
    final proofFilename = input.proofFilename;
    final proofOriginalName = input.proofOriginalName;
    var proofSizeBytes = input.proofSizeBytes;

    if (proofFilename != null && proofFilename.isNotEmpty) {
      final proofFile = await proofStorage.resolveSafeFile(proofFilename);
      proofSizeBytes ??= await proofFile.length();
    }

    var qrisRef = input.qrisRef;
    String? qrisNspn;
    if (input.method == PaymentMethod.qris) {
      qrisNspn = '93600523001';
      if (qrisRef == null || qrisRef.trim().isEmpty) {
        final hh = now.hour.toString().padLeft(2, '0');
        final mm = now.minute.toString().padLeft(2, '0');
        final ss = now.second.toString().padLeft(2, '0');
        qrisRef = 'QRIS-$hh$mm$ss';
      }
    }

    final status =
        input.direction == TransactionDirection.inflow ? 'LUNAS' : 'KELUAR';
    final db = await database.database;

    final insertedRow = await db.transaction((txn) async {
      final result = await _insertTransactionAtomic(
        txn: txn,
        direction: input.direction.apiValue,
        method: input.method.apiValue,
        category: input.category,
        title: input.title.trim(),
        amountIdr: input.amountIdr,
        note: input.note.trim(),
        relatedTxCode: null,
        proofFilename: proofFilename,
        proofOriginalName: proofOriginalName,
        proofSizeBytes: proofSizeBytes,
        qrisRef: qrisRef,
        qrisNspn: qrisNspn,
        status: status,
        occurredAt: occurredAt,
      );
      return result.inserted;
    });

    return _rowToTransaction(insertedRow, const <String>{});
  }

  @override
  Future<CashflowTransaction> voidTransaction(int txId) async {
    final now = _nowProvider();
    final occurredAt = formatWibIso(now);
    final db = await database.database;

    final insertedRow = await db.transaction((txn) async {
      final allRows = await txn.query('transactions', orderBy: 'id ASC');
      final integrity = _hashService.verifyChain(allRows);
      if (!integrity.valid) {
        throw const LedgerException(
          'Rantai integritas SHA-256 tidak valid; koreksi transaksi dikunci.',
          code: 'INTEGRITY_LOCK',
        );
      }

      final targetRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: <Object?>[txId],
      );
      if (targetRows.isEmpty) {
        throw const LedgerException(
          'Transaksi tidak ditemukan.',
          code: 'NOT_FOUND',
        );
      }
      final target = targetRows.first;
      if ('${target['category']}' == 'KOREKSI') {
        throw const LedgerException(
          'Entri koreksi tidak dapat dibatalkan ulang.',
          code: 'VALIDATION_ERROR',
        );
      }

      final targetCode = '${target['tx_code']}';
      final existingVoid = await txn.query(
        'transactions',
        columns: const <String>['id'],
        where: "category = 'KOREKSI' AND related_tx_code = ?",
        whereArgs: <Object?>[targetCode],
      );
      if (existingVoid.isNotEmpty) {
        throw const LedgerException(
          'Transaksi ini sudah pernah dibatalkan.',
          code: 'VALIDATION_ERROR',
        );
      }

      final reverseDirection = '${target['direction']}' == 'IN' ? 'OUT' : 'IN';
      final method = '${target['method']}';
      final amount = (target['amount_idr'] as num).toInt();

      final balances = _computeBalancesFromRows(allRows);
      if (reverseDirection == 'OUT') {
        if (method == 'CASH' && amount > balances.cashBalance) {
          throw const LedgerException(
            'Tidak bisa membatalkan karena sisa kas laci tidak mencukupi.',
            code: 'INSUFFICIENT_BALANCE',
          );
        }
        if (method == 'QRIS' && amount > balances.qrisBalance) {
          throw const LedgerException(
            'Tidak bisa membatalkan karena saldo QRIS tidak mencukupi.',
            code: 'INSUFFICIENT_BALANCE',
          );
        }
      }

      final nextIdResult = await txn.rawQuery(
        'SELECT COALESCE(MAX(id), 0) + 1 AS next_id FROM transactions',
      );
      final nextSeq = (nextIdResult.first['next_id'] as num).toInt();
      final dayCompact = occurredAt.substring(0, 10).replaceAll('-', '');
      final txCode =
          'TX-$reverseDirection-$dayCompact-${nextSeq.toString().padLeft(4, '0')}';

      final prevHash = integrity.checkedCount > 0
          ? integrity.latestHash
          : HashChainService.genesisHash;
      final title = 'Koreksi: ${target['title']}';
      final recordHash = _hashService.computeRecordHash(
        prevHash: prevHash,
        txCode: txCode,
        direction: reverseDirection,
        method: method,
        category: 'KOREKSI',
        amountIdr: amount,
        occurredAt: occurredAt,
      );

      final insertedId = await txn.insert('transactions', <String, Object?>{
        'tx_code': txCode,
        'direction': reverseDirection,
        'method': method,
        'category': 'KOREKSI',
        'title': title,
        'amount_idr': amount,
        'note': 'Pembatalan transaksi $targetCode',
        'related_tx_code': targetCode,
        'proof_filename': null,
        'proof_original_name': null,
        'proof_size_bytes': null,
        'qris_ref': null,
        'qris_nspn': null,
        'status': 'KOREKSI',
        'occurred_at': occurredAt,
        'prev_hash': prevHash,
        'record_hash': recordHash,
      });

      final insertedRows = await txn.query(
        'transactions',
        where: 'id = ?',
        whereArgs: <Object?>[insertedId],
      );
      return insertedRows.first;
    });

    return _rowToTransaction(insertedRow, const <String>{});
  }

  @override
  Future<WithdrawalReceipt> createWithdrawal({
    required int amountIdr,
    PaymentMethod method = PaymentMethod.cash,
    WithdrawalCategory category = WithdrawalCategory.operasionalLain,
    String note = '',
  }) async {
    if (amountIdr <= 0) {
      throw const LedgerException(
        'Nominal penarikan harus lebih dari Rp 0.',
        code: 'INVALID_AMOUNT',
      );
    }

    final now = _nowProvider();
    final occurredAt = formatWibIso(now);
    final trimmedNote = note.trim();
    final title = (category == WithdrawalCategory.operasionalLain &&
            trimmedNote.isEmpty)
        ? (method == PaymentMethod.qris ? 'Tarik Saldo QRIS' : 'Tarik Saldo Cash')
        : (_withdrawalTitles[category] ?? category.title);
    final db = await database.database;

    final result = await db.transaction((txn) async {
      return _insertTransactionAtomic(
        txn: txn,
        direction: 'OUT',
        method: method.apiValue,
        category: category.apiValue,
        title: title,
        amountIdr: amountIdr,
        note: trimmedNote,
        relatedTxCode: null,
        proofFilename: null,
        proofOriginalName: null,
        proofSizeBytes: null,
        qrisRef: null,
        qrisNspn: null,
        status: 'KELUAR',
        occurredAt: occurredAt,
      );
    });

    final previousBalance = method == PaymentMethod.qris
        ? result.previousQrisBalance
        : result.previousCashBalance;

    return WithdrawalReceipt(
      transaction: _rowToTransaction(result.inserted, const <String>{}),
      previousDrawerCashIdr: previousBalance,
      withdrawnAmountIdr: amountIdr,
      remainingDrawerCashIdr: previousBalance - amountIdr,
    );
  }

  Future<({Map<String, Object?> inserted, int previousCashBalance, int previousQrisBalance})>
      _insertTransactionAtomic({
    required Transaction txn,
    required String direction,
    required String method,
    required String category,
    required String title,
    required int amountIdr,
    required String note,
    required String? relatedTxCode,
    required String? proofFilename,
    required String? proofOriginalName,
    required int? proofSizeBytes,
    required String? qrisRef,
    required String? qrisNspn,
    required String status,
    required String occurredAt,
  }) async {
    final allRows = await txn.query('transactions', orderBy: 'id ASC');
    final integrity = _hashService.verifyChain(allRows);
    if (!integrity.valid) {
      throw const LedgerException(
        'Rantai integritas SHA-256 tidak valid; penulisan dikunci sementara untuk audit.',
        code: 'INTEGRITY_LOCK',
      );
    }

    final balances = _computeBalancesFromRows(allRows);
    if (direction == 'OUT') {
      if (method == 'CASH' && amountIdr > balances.cashBalance) {
        throw LedgerException(
          'Nominal melebihi sisa kas fisik di laci (maks Rp ${_formatDotThousands(balances.cashBalance)}).',
          code: 'INSUFFICIENT_BALANCE',
        );
      }
      if (method == 'QRIS' && amountIdr > balances.qrisBalance) {
        throw LedgerException(
          'Nominal melebihi saldo QRIS saat ini (maks Rp ${_formatDotThousands(balances.qrisBalance)}).',
          code: 'INSUFFICIENT_BALANCE',
        );
      }
    }

    final nextIdResult = await txn.rawQuery(
      'SELECT COALESCE(MAX(id), 0) + 1 AS next_id FROM transactions',
    );
    final nextSeq = (nextIdResult.first['next_id'] as num).toInt();
    final dayCompact = occurredAt.substring(0, 10).replaceAll('-', '');
    final txCode =
        'TX-$direction-$dayCompact-${nextSeq.toString().padLeft(4, '0')}';

    final prevHash = integrity.checkedCount > 0
        ? integrity.latestHash
        : HashChainService.genesisHash;
    final recordHash = _hashService.computeRecordHash(
      prevHash: prevHash,
      txCode: txCode,
      direction: direction,
      method: method,
      category: category,
      amountIdr: amountIdr,
      occurredAt: occurredAt,
    );

    final insertedId = await txn.insert('transactions', <String, Object?>{
      'tx_code': txCode,
      'direction': direction,
      'method': method,
      'category': category,
      'title': title,
      'amount_idr': amountIdr,
      'note': note,
      'related_tx_code': relatedTxCode,
      'proof_filename': proofFilename,
      'proof_original_name': proofOriginalName,
      'proof_size_bytes': proofSizeBytes,
      'qris_ref': qrisRef,
      'qris_nspn': qrisNspn,
      'status': status,
      'occurred_at': occurredAt,
      'prev_hash': prevHash,
      'record_hash': recordHash,
    });

    final insertedRows = await txn.query(
      'transactions',
      where: 'id = ?',
      whereArgs: <Object?>[insertedId],
    );
    return (
      inserted: insertedRows.first,
      previousCashBalance: balances.cashBalance,
      previousQrisBalance: balances.qrisBalance,
    );
  }

  Future<Map<String, Object?>> _fetchSettingsRow(Database db) async {
    final rows = await db.query('ledger_settings', where: 'id = 1');
    if (rows.isEmpty) {
      throw const LedgerException(
        'Pengaturan kasir lokal belum tersedia.',
        code: 'SETTINGS_MISSING',
      );
    }
    return rows.first;
  }

  Future<List<Map<String, Object?>>> _fetchAllTransactionRows(Database db) {
    return db.query('transactions', orderBy: 'id ASC');
  }

  ({int cashBalance, int qrisBalance}) _computeBalancesFromRows(
    List<Map<String, Object?>> rows,
  ) {
    var cash = 0;
    var qris = 0;
    for (final row in rows) {
      final amount = (row['amount_idr'] as num).toInt();
      final signed = row['direction'] == 'IN' ? amount : -amount;
      if (row['method'] == 'CASH') {
        cash += signed;
      } else {
        qris += signed;
      }
    }
    return (cashBalance: cash, qrisBalance: qris);
  }

  Set<String> _voidedCodeSet(List<Map<String, Object?>> rows) {
    return rows
        .where(
          (r) =>
              r['category'] == 'KOREKSI' &&
              r['related_tx_code'] != null &&
              '${r['related_tx_code']}'.isNotEmpty,
        )
        .map((r) => '${r['related_tx_code']}')
        .toSet();
  }

  bool _isActiveGrossSale(
    Map<String, Object?> row,
    Set<String> voidedCodes,
  ) {
    return row['direction'] == 'IN' &&
        row['category'] != 'KOREKSI' &&
        !voidedCodes.contains('${row['tx_code']}');
  }

  CashflowTransaction _rowToTransaction(
    Map<String, Object?> row,
    Set<String> voidedCodes,
  ) {
    final proofFilename = row['proof_filename'] as String?;
    final localProofPath = proofStorage.resolvePathSync(proofFilename);
    final txCode = '${row['tx_code'] ?? ''}';
    return CashflowTransaction(
      id: (row['id'] as num).toInt(),
      txCode: txCode,
      direction: TransactionDirection.fromApi('${row['direction'] ?? 'IN'}'),
      method: PaymentMethod.fromApi('${row['method'] ?? 'CASH'}'),
      category: '${row['category'] ?? 'PENJUALAN'}',
      title: '${row['title'] ?? ''}',
      amountIdr: (row['amount_idr'] as num).toInt(),
      note: '${row['note'] ?? ''}',
      relatedTxCode: row['related_tx_code'] as String?,
      isVoided: voidedCodes.contains(txCode),
      hasProof: proofFilename != null && proofFilename.isNotEmpty,
      proofFilename: proofFilename,
      proofOriginalName: row['proof_original_name'] as String?,
      proofSizeBytes: (row['proof_size_bytes'] as num?)?.toInt(),
      proofUrl: localProofPath,
      qrisRef: row['qris_ref'] as String?,
      qrisNspn: row['qris_nspn'] as String?,
      status: '${row['status'] ?? 'LUNAS'}',
      occurredAt: '${row['occurred_at'] ?? ''}',
    );
  }

  DateTime _rowWibDate(String isoTimestamp) {
    final parsed = DateTime.tryParse(isoTimestamp);
    if (parsed == null) {
      return DateTime(1970);
    }
    final wib = parsed.toUtc().add(const Duration(hours: 7));
    return DateTime(wib.year, wib.month, wib.day);
  }

  DateTime _parseDateOnly(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) {
      return DateTime(1970);
    }
    return DateTime(
      int.tryParse(parts[0]) ?? 1970,
      int.tryParse(parts[1]) ?? 1,
      int.tryParse(parts[2]) ?? 1,
    );
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  String _formatDayGroupLabel(DateTime day, DateTime today) {
    final dd = day.day.toString().padLeft(2, '0');
    final datePart = '$dd ${_monthsShort[day.month]} ${day.year}';
    if (day == today) {
      return '$datePart • REKAP HARI INI';
    }
    if (day == today.subtract(const Duration(days: 1))) {
      return '$datePart • REKAP KEMARIN';
    }
    return '$datePart • REKAP HARIAN';
  }

  String _formatDotThousands(int amount) {
    final digits = amount.abs().toString();
    final buf = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buf.write('.');
      }
      buf.write(digits[i]);
    }
    return amount < 0 ? '-$buf' : '$buf';
  }
}

