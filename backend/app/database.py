from contextlib import contextmanager
from pathlib import Path
import sqlite3
from typing import Iterator

from app.config import now_wib

SCHEMA_SQL = """
CREATE TABLE IF NOT EXISTS ledger_meta (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS ledger_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    merchant_name TEXT NOT NULL DEFAULT 'Quick Cashflow POS',
    shift_label TEXT NOT NULL DEFAULT 'SHIFT PAGI • KASIR 01',
    terminal_id TEXT NOT NULL DEFAULT '#ID-JKT-098',
    target_kas_kecil_idr INTEGER NOT NULL DEFAULT 500000,
    updated_at TEXT NOT NULL
);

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
);

CREATE TABLE IF NOT EXISTS quick_presets (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    label TEXT NOT NULL,
    amount_idr INTEGER NOT NULL CHECK (amount_idr > 0),
    default_method TEXT NOT NULL DEFAULT 'CASH' CHECK (default_method IN ('CASH', 'QRIS')),
    sort_order INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_transactions_occurred_at
    ON transactions (occurred_at DESC);

CREATE INDEX IF NOT EXISTS idx_transactions_method_direction
    ON transactions (method, direction);
"""


def _configure_connection(conn: sqlite3.Connection) -> sqlite3.Connection:
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute("PRAGMA foreign_keys=ON;")
    conn.execute("PRAGMA busy_timeout=5000;")
    return conn


@contextmanager
def get_connection(db_path: Path) -> Iterator[sqlite3.Connection]:
    """Open a configured SQLite connection and close it reliably."""
    conn = sqlite3.connect(str(db_path), timeout=5.0, isolation_level=None)
    try:
        yield _configure_connection(conn)
    finally:
        conn.close()


def init_database(db_path: Path) -> None:
    """Create schema tables, indexes, and singleton default settings idempotently."""
    db_path.parent.mkdir(parents=True, exist_ok=True)
    with get_connection(db_path) as conn:
        conn.executescript(SCHEMA_SQL)
        conn.execute(
            """
            INSERT OR IGNORE INTO ledger_settings (
                id, merchant_name, shift_label, terminal_id, target_kas_kecil_idr, updated_at
            ) VALUES (1, 'Quick Cashflow POS', 'SHIFT PAGI • KASIR 01', '#ID-JKT-098', 500000, ?)
            """,
            (now_wib().isoformat(),),
        )
