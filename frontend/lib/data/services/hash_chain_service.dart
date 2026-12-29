import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:quick_cashflow_ledger/domain/models/transaction.dart';

/// Computes and verifies the append-only SHA-256 hash chain over SQLite rows.
class HashChainService {
  const HashChainService();

  /// Initial predecessor digest used for the first row in the ledger.
  static const String genesisHash = 'GENESIS';

  /// Computes SHA-256 hex digest chaining a transaction row to [prevHash].
  String computeRecordHash({
    required String prevHash,
    required String txCode,
    required String direction,
    required String method,
    required String category,
    required int amountIdr,
    required String occurredAt,
  }) {
    final payload =
        '$prevHash|$txCode|$direction|$method|$category|$amountIdr|$occurredAt';
    return sha256.convert(utf8.encode(payload)).toString();
  }

  /// Verifies sequential integrity from [genesisHash] through all persisted [rows].
  IntegrityStatus verifyChain(List<Map<String, Object?>> rows) {
    var expectedPrev = genesisHash;
    var checked = 0;

    for (final row in rows) {
      checked += 1;
      final txCode = '${row['tx_code'] ?? ''}';
      final storedPrev = '${row['prev_hash'] ?? ''}';
      if (storedPrev != expectedPrev) {
        return IntegrityStatus(
          valid: false,
          checkedCount: checked,
          latestHash: expectedPrev,
          brokenTxCode: txCode,
        );
      }

      final recomputed = computeRecordHash(
        prevHash: expectedPrev,
        txCode: txCode,
        direction: '${row['direction'] ?? ''}',
        method: '${row['method'] ?? ''}',
        category: '${row['category'] ?? ''}',
        amountIdr: (row['amount_idr'] as num?)?.toInt() ?? 0,
        occurredAt: '${row['occurred_at'] ?? ''}',
      );
      final storedRecord = '${row['record_hash'] ?? ''}';
      if (storedRecord != recomputed) {
        return IntegrityStatus(
          valid: false,
          checkedCount: checked,
          latestHash: storedRecord,
          brokenTxCode: txCode,
        );
      }

      expectedPrev = recomputed;
    }

    return IntegrityStatus(
      valid: true,
      checkedCount: checked,
      latestHash: expectedPrev,
    );
  }
}

