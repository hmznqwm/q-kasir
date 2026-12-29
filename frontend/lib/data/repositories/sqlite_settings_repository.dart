import 'package:quick_cashflow_ledger/data/repositories/settings_repository.dart';
import 'package:quick_cashflow_ledger/data/services/local_database.dart';
import 'package:quick_cashflow_ledger/domain/exceptions/ledger_exception.dart';

/// Offline SQLite-backed [SettingsRepository] persisted on device memory.
class SqliteSettingsRepository implements SettingsRepository {
  /// Creates a [SqliteSettingsRepository].
  SqliteSettingsRepository({
    required this.database,
    DateTime Function()? nowProvider,
  }) : _nowProvider = nowProvider ?? defaultNowWib;

  /// Local SQLite database manager.
  final LocalDatabase database;

  final DateTime Function() _nowProvider;

  @override
  Future<LedgerSettings> fetchSettings() async {
    final db = await database.database;
    final rows = await db.query('ledger_settings', where: 'id = 1');
    if (rows.isEmpty) {
      throw const LedgerException(
        'Pengaturan kasir lokal tidak ditemukan.',
        code: 'SETTINGS_MISSING',
      );
    }
    return _rowToSettings(rows.first);
  }

  @override
  Future<LedgerSettings> updateTargetKasKecil(int targetIdr) async {
    if (targetIdr < 0) {
      throw const LedgerException(
        'Target kas kecil tidak boleh negatif.',
        code: 'INVALID_TARGET',
      );
    }
    final db = await database.database;
    final updatedAt = formatWibIso(_nowProvider());
    await db.update(
      'ledger_settings',
      <String, Object?>{
        'target_kas_kecil_idr': targetIdr,
        'updated_at': updatedAt,
      },
      where: 'id = 1',
    );
    return fetchSettings();
  }

  @override
  Future<LedgerSettings> updateShift({
    String? shiftLabel,
    String? terminalId,
  }) async {
    final db = await database.database;
    final current = await fetchSettings();
    final updatedAt = formatWibIso(_nowProvider());
    await db.update(
      'ledger_settings',
      <String, Object?>{
        'shift_label': (shiftLabel != null && shiftLabel.trim().isNotEmpty)
            ? shiftLabel.trim()
            : current.shiftLabel,
        'terminal_id': (terminalId != null && terminalId.trim().isNotEmpty)
            ? terminalId.trim()
            : current.terminalId,
        'updated_at': updatedAt,
      },
      where: 'id = 1',
    );
    return fetchSettings();
  }

  LedgerSettings _rowToSettings(Map<String, Object?> row) {
    return LedgerSettings(
      merchantName: '${row['merchant_name'] ?? 'Quick Cashflow POS'}',
      shiftLabel: '${row['shift_label'] ?? ''}',
      terminalId: '${row['terminal_id'] ?? ''}',
      targetKasKecilIdr: (row['target_kas_kecil_idr'] as num?)?.toInt() ?? 0,
      updatedAt: '${row['updated_at'] ?? ''}',
    );
  }
}

