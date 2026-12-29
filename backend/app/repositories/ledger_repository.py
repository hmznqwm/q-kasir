from dataclasses import dataclass
from pathlib import Path
import sqlite3
from typing import Any

from app.database import get_connection
from app.services.hash_service import GENESIS_HASH, IntegrityResult, compute_record_hash, verify_chain


class LedgerRepositoryError(Exception):
    """Base domain error raised from repository atomic mutations."""


class IntegrityLockError(LedgerRepositoryError):
    """Raised when stored ledger hashes fail verification and block writes."""


class InsufficientBalanceError(LedgerRepositoryError):
    """Raised when an outflow or void would leave a negative channel balance."""


class DomainValidationError(LedgerRepositoryError):
    """Raised when a domain invariant fails (e.g., already voided)."""


class TransactionNotFoundError(LedgerRepositoryError):
    """Raised when a target transaction ID does not exist."""


@dataclass(frozen=True)
class NewTransactionPayload:
    direction: str
    method: str
    category: str
    title: str
    amount_idr: int
    note: str
    related_tx_code: str | None
    proof_filename: str | None
    proof_original_name: str | None
    proof_size_bytes: int | None
    qris_ref: str | None
    qris_nspn: str | None
    status: str
    occurred_at: str


def _compute_channel_balances(conn: sqlite3.Connection) -> tuple[int, int]:
    row = conn.execute(
        """
        SELECT
            COALESCE(SUM(CASE
                WHEN method='CASH' AND direction='IN' THEN amount_idr
                WHEN method='CASH' AND direction='OUT' THEN -amount_idr
                ELSE 0 END), 0) AS cash_balance,
            COALESCE(SUM(CASE
                WHEN method='QRIS' AND direction='IN' THEN amount_idr
                WHEN method='QRIS' AND direction='OUT' THEN -amount_idr
                ELSE 0 END), 0) AS qris_balance
        FROM transactions
        """
    ).fetchone()
    return int(row["cash_balance"]), int(row["qris_balance"])


def _verify_chain_conn(conn: sqlite3.Connection) -> IntegrityResult:
    rows = conn.execute("SELECT * FROM transactions ORDER BY id ASC").fetchall()
    return verify_chain([dict(r) for r in rows])


class LedgerRepository:
    """Parameterized SQLite data access layer for Quick Cashflow Ledger."""

    def __init__(self, db_path: Path) -> None:
        self.db_path = db_path

    def fetch_all_transactions(self) -> list[dict[str, Any]]:
        """Return all transactions sorted by insertion id ascending."""
        with get_connection(self.db_path) as conn:
            rows = conn.execute("SELECT * FROM transactions ORDER BY id ASC").fetchall()
            return [dict(r) for r in rows]

    def fetch_settings(self) -> dict[str, Any]:
        """Return singleton ledger_settings row."""
        with get_connection(self.db_path) as conn:
            row = conn.execute("SELECT * FROM ledger_settings WHERE id = 1").fetchone()
            assert row is not None
            return dict(row)

    def update_settings(
        self,
        *,
        merchant_name: str | None,
        shift_label: str | None,
        terminal_id: str | None,
        target_kas_kecil_idr: int | None,
        updated_at: str,
    ) -> dict[str, Any]:
        """Update configurable merchant, shift, or petty-cash target settings."""
        with get_connection(self.db_path) as conn:
            conn.execute("BEGIN IMMEDIATE")
            try:
                current = conn.execute("SELECT * FROM ledger_settings WHERE id = 1").fetchone()
                assert current is not None
                conn.execute(
                    """
                    UPDATE ledger_settings
                    SET merchant_name = ?,
                        shift_label = ?,
                        terminal_id = ?,
                        target_kas_kecil_idr = ?,
                        updated_at = ?
                    WHERE id = 1
                    """,
                    (
                        merchant_name if merchant_name is not None else current["merchant_name"],
                        shift_label if shift_label is not None else current["shift_label"],
                        terminal_id if terminal_id is not None else current["terminal_id"],
                        (
                            target_kas_kecil_idr
                            if target_kas_kecil_idr is not None
                            else int(current["target_kas_kecil_idr"])
                        ),
                        updated_at,
                    ),
                )
                updated = conn.execute("SELECT * FROM ledger_settings WHERE id = 1").fetchone()
                conn.execute("COMMIT")
                assert updated is not None
                return dict(updated)
            except Exception:
                conn.execute("ROLLBACK")
                raise

    def fetch_quick_presets(self) -> list[dict[str, Any]]:
        """Return sorted 1-tap preset configurations."""
        with get_connection(self.db_path) as conn:
            rows = conn.execute(
                "SELECT * FROM quick_presets ORDER BY sort_order ASC, id ASC"
            ).fetchall()
            return [dict(r) for r in rows]

    def insert_transaction_atomic(
        self, payload: NewTransactionPayload
    ) -> tuple[dict[str, Any], int, int]:
        """Atomically verify chain integrity & balance, then append transaction.

        Returns `(inserted_row, previous_drawer_cash, previous_qris_balance)`.
        """
        with get_connection(self.db_path) as conn:
            conn.execute("BEGIN IMMEDIATE")
            try:
                integrity = _verify_chain_conn(conn)
                if not integrity.valid:
                    raise IntegrityLockError(
                        "Rantai integritas SHA-256 tidak valid; penulisan dikunci sementara untuk audit."
                    )

                cash_balance, qris_balance = _compute_channel_balances(conn)
                if payload.direction == "OUT":
                    if payload.method == "CASH" and payload.amount_idr > cash_balance:
                        raise InsufficientBalanceError(
                            f"Nominal melebihi sisa kas fisik di laci (maks Rp {cash_balance:,}).".replace(",", ".")
                        )
                    if payload.method == "QRIS" and payload.amount_idr > qris_balance:
                        raise InsufficientBalanceError(
                            f"Nominal melebihi saldo QRIS saat ini (maks Rp {qris_balance:,}).".replace(",", ".")
                        )

                next_id_row = conn.execute(
                    "SELECT COALESCE(MAX(id), 0) + 1 AS next_id FROM transactions"
                ).fetchone()
                next_seq = int(next_id_row["next_id"])
                day_compact = payload.occurred_at[:10].replace("-", "")
                tx_code = f"TX-{payload.direction}-{day_compact}-{next_seq:04d}"

                prev_hash = integrity.latest_hash if integrity.checked_count > 0 else GENESIS_HASH
                record_hash = compute_record_hash(
                    prev_hash=prev_hash,
                    tx_code=tx_code,
                    direction=payload.direction,
                    method=payload.method,
                    category=payload.category,
                    amount_idr=payload.amount_idr,
                    occurred_at=payload.occurred_at,
                )

                cur = conn.execute(
                    """
                    INSERT INTO transactions (
                        tx_code, direction, method, category, title, amount_idr, note,
                        related_tx_code, proof_filename, proof_original_name, proof_size_bytes,
                        qris_ref, qris_nspn, status, occurred_at, prev_hash, record_hash
                    ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                    """,
                    (
                        tx_code,
                        payload.direction,
                        payload.method,
                        payload.category,
                        payload.title,
                        payload.amount_idr,
                        payload.note,
                        payload.related_tx_code,
                        payload.proof_filename,
                        payload.proof_original_name,
                        payload.proof_size_bytes,
                        payload.qris_ref,
                        payload.qris_nspn,
                        payload.status,
                        payload.occurred_at,
                        prev_hash,
                        record_hash,
                    ),
                )
                row = conn.execute(
                    "SELECT * FROM transactions WHERE id = ?",
                    (cur.lastrowid,),
                ).fetchone()
                conn.execute("COMMIT")
                assert row is not None
                return dict(row), cash_balance, qris_balance
            except Exception:
                conn.execute("ROLLBACK")
                raise

    def insert_void_atomic(self, target_tx_id: int, occurred_at: str) -> dict[str, Any]:
        """Atomically append a compensating KOREKSI entry for an unvoided transaction."""
        with get_connection(self.db_path) as conn:
            conn.execute("BEGIN IMMEDIATE")
            try:
                integrity = _verify_chain_conn(conn)
                if not integrity.valid:
                    raise IntegrityLockError(
                        "Rantai integritas SHA-256 tidak valid; koreksi transaksi dikunci."
                    )

                target = conn.execute(
                    "SELECT * FROM transactions WHERE id = ?",
                    (target_tx_id,),
                ).fetchone()
                if target is None:
                    raise TransactionNotFoundError("Transaksi tidak ditemukan.")
                if str(target["category"]) == "KOREKSI":
                    raise DomainValidationError("Entri koreksi tidak dapat dibatalkan ulang.")

                existing_void = conn.execute(
                    "SELECT id FROM transactions WHERE category = 'KOREKSI' AND related_tx_code = ?",
                    (target["tx_code"],),
                ).fetchone()
                if existing_void is not None:
                    raise DomainValidationError("Transaksi ini sudah pernah dibatalkan.")

                reverse_direction = "OUT" if str(target["direction"]) == "IN" else "IN"
                method = str(target["method"])
                amount = int(target["amount_idr"])
                cash_balance, qris_balance = _compute_channel_balances(conn)
                if reverse_direction == "OUT":
                    if method == "CASH" and amount > cash_balance:
                        raise InsufficientBalanceError(
                            "Tidak bisa membatalkan karena sisa kas laci tidak mencukupi."
                        )
                    if method == "QRIS" and amount > qris_balance:
                        raise InsufficientBalanceError(
                            "Tidak bisa membatalkan karena saldo QRIS tidak mencukupi."
                        )

                next_id_row = conn.execute(
                    "SELECT COALESCE(MAX(id), 0) + 1 AS next_id FROM transactions"
                ).fetchone()
                next_seq = int(next_id_row["next_id"])
                day_compact = occurred_at[:10].replace("-", "")
                tx_code = f"TX-{reverse_direction}-{day_compact}-{next_seq:04d}"

                prev_hash = integrity.latest_hash if integrity.checked_count > 0 else GENESIS_HASH
                title = f"Koreksi: {target['title']}"
                record_hash = compute_record_hash(
                    prev_hash=prev_hash,
                    tx_code=tx_code,
                    direction=reverse_direction,
                    method=method,
                    category="KOREKSI",
                    amount_idr=amount,
                    occurred_at=occurred_at,
                )

                cur = conn.execute(
                    """
                    INSERT INTO transactions (
                        tx_code, direction, method, category, title, amount_idr, note,
                        related_tx_code, proof_filename, proof_original_name, proof_size_bytes,
                        qris_ref, qris_nspn, status, occurred_at, prev_hash, record_hash
                    ) VALUES (?, ?, ?, 'KOREKSI', ?, ?, ?, ?, NULL, NULL, NULL, NULL, NULL, 'KOREKSI', ?, ?, ?)
                    """,
                    (
                        tx_code,
                        reverse_direction,
                        method,
                        title,
                        amount,
                        f"Pembatalan transaksi {target['tx_code']}",
                        str(target["tx_code"]),
                        occurred_at,
                        prev_hash,
                        record_hash,
                    ),
                )
                row = conn.execute(
                    "SELECT * FROM transactions WHERE id = ?",
                    (cur.lastrowid,),
                ).fetchone()
                conn.execute("COMMIT")
                assert row is not None
                return dict(row)
            except Exception:
                conn.execute("ROLLBACK")
                raise
