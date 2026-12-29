import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Current WIB (+07:00) wall-clock timestamp helper.
DateTime defaultNowWib() =>
    DateTime.now().toUtc().add(const Duration(hours: 7));

/// Formats a WIB wall-clock [DateTime] as ISO-8601 `+07:00` string.
String formatWibIso(DateTime wib) {
  final y = wib.year.toString().padLeft(4, '0');
  final m = wib.month.toString().padLeft(2, '0');
  final d = wib.day.toString().padLeft(2, '0');
  final hh = wib.hour.toString().padLeft(2, '0');
  final mm = wib.minute.toString().padLeft(2, '0');
  final ss = wib.second.toString().padLeft(2, '0');
  final micro = wib.microsecond.toString().padLeft(6, '0');
  return '$y-$m-${d}T$hh:$mm:$ss.$micro+07:00';
}

/// Local SQLite database manager storing all ledger data in device memory.
class LocalDatabase {
  LocalDatabase._(this._db);

  final Database _db;

  /// Active SQLite [Database] handle.
  Future<Database> get database async => _db;

  /// Default preset entries created once on fresh install (with Rp 0 balance).
  static const List<({String label, int amountIdr, String method, int sortOrder})>
      defaultPresets = <({String label, int amountIdr, String method, int sortOrder})>[
    (
      label: 'Paket A (Kopi Susu)',
      amountIdr: 10000,
      method: 'CASH',
      sortOrder: 1,
    ),
    (
      label: 'Paket B (Kopi + Toast)',
      amountIdr: 15000,
      method: 'CASH',
      sortOrder: 2,
    ),
    (
      label: 'Paket Hemat Siang',
      amountIdr: 25000,
      method: 'CASH',
      sortOrder: 3,
    ),
    (
      label: 'Custom / Multi Order',
      amountIdr: 50000,
      method: 'CASH',
      sortOrder: 4,
    ),
  ];

  /// Opens the default SQLite database inside the device's app support directory.
  static Future<LocalDatabase> openDefault({
    DateTime Function()? nowProvider,
  }) async {
    final supportDir = await getApplicationSupportDirectory();
    if (!await supportDir.exists()) {
      await supportDir.create(recursive: true);
    }
    final dbPath = p.join(supportDir.path, 'quick_cashflow_ledger.db');
    DatabaseFactory factory;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux)) {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
    } else {
      factory = databaseFactory;
    }
    return openAtPath(
      dbPath,
      factory: factory,
      nowProvider: nowProvider,
    );
  }

  /// Opens or initializes a SQLite database at [dbPath].
  static Future<LocalDatabase> openAtPath(
    String dbPath, {
    DatabaseFactory? factory,
    DateTime Function()? nowProvider,
  }) async {
    final effectiveFactory = factory ?? databaseFactory;
    final parent = Directory(p.dirname(dbPath));
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }

    final db = await effectiveFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON;');
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onOpen: (db) async {
          await _createSchema(db);
          await _ensureInitialDefaults(db, nowProvider ?? defaultNowWib);
        },
      ),
    );
    return LocalDatabase._(db);
  }

  /// Closes the underlying SQLite connection.
  Future<void> close() => _db.close();

  static Future<void> _createSchema(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ledger_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ledger_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        merchant_name TEXT NOT NULL DEFAULT 'Quick Cashflow POS',
        shift_label TEXT NOT NULL DEFAULT 'SHIFT PAGI • KASIR 01',
        terminal_id TEXT NOT NULL DEFAULT '#ID-JKT-098',
        target_kas_kecil_idr INTEGER NOT NULL DEFAULT 500000,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tx_code TEXT NOT NULL UNIQUE,
        direction TEXT NOT NULL CHECK (direction IN ('IN', 'OUT')),
        method TEXT NOT NULL CHECK (method IN ('CASH', 'QRIS')),
        category TEXT NOT NULL,
        title TEXT NOT NULL,
        amount_idr INTEGER NOT NULL CHECK (amount_idr > 0),
        note TEXT NOT NULL DEFAULT '',
        related_tx_code TEXT,
        proof_filename TEXT,
        proof_original_name TEXT,
        proof_size_bytes INTEGER,
        qris_ref TEXT,
        qris_nspn TEXT,
        status TEXT NOT NULL DEFAULT 'LUNAS',
        occurred_at TEXT NOT NULL,
        prev_hash TEXT NOT NULL,
        record_hash TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quick_presets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT NOT NULL,
        amount_idr INTEGER NOT NULL CHECK (amount_idr > 0),
        default_method TEXT NOT NULL DEFAULT 'CASH' CHECK (default_method IN ('CASH', 'QRIS')),
        sort_order INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_occurred_at
      ON transactions (occurred_at DESC)
    ''');
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_transactions_method_direction
      ON transactions (method, direction)
    ''');
  }

  static Future<void> _ensureInitialDefaults(
    Database db,
    DateTime Function() nowProvider,
  ) async {
    await db.transaction((txn) async {
      final nowIso = formatWibIso(nowProvider());
      await txn.rawInsert(
        '''
        INSERT OR IGNORE INTO ledger_settings (
          id, merchant_name, shift_label, terminal_id, target_kas_kecil_idr, updated_at
        ) VALUES (1, 'Quick Cashflow POS', 'SHIFT PAGI • KASIR 01', '#ID-JKT-098', 500000, ?)
        ''',
        <Object?>[nowIso],
      );

      final presetCountRows = await txn.rawQuery(
        'SELECT COUNT(*) AS cnt FROM quick_presets',
      );
      final presetCount =
          (presetCountRows.first['cnt'] as num?)?.toInt() ?? 0;
      if (presetCount == 0) {
        for (final preset in defaultPresets) {
          await txn.insert('quick_presets', <String, Object?>{
            'label': preset.label,
            'amount_idr': preset.amountIdr,
            'default_method': preset.method,
            'sort_order': preset.sortOrder,
          });
        }
      }

      await txn.rawInsert(
        "INSERT OR IGNORE INTO ledger_meta (key, value) VALUES ('initialized_local_v1', '1')",
      );
    });
  }
}
